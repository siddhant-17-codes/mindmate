// One Durable Object per user, each with its own SQLite table of daily counts.
// A Durable Object processes requests one at a time, so increments never race.
import { DurableObject } from 'cloudflare:workers';
import { nextUtcMidnight, utcDay, type Quota, type QuotaKind, type QuotaResult } from './quota';

export class QuotaCounter extends DurableObject {
  constructor(ctx: DurableObjectState, env: Cloudflare.Env) {
    super(ctx, env);
    ctx.storage.sql.exec(
      `CREATE TABLE IF NOT EXISTS usage (
         day TEXT NOT NULL, kind TEXT NOT NULL, n INTEGER NOT NULL,
         PRIMARY KEY (day, kind))`,
    );
    ctx.storage.sql.exec(`CREATE TABLE IF NOT EXISTS breaker (name TEXT PRIMARY KEY, until INTEGER NOT NULL)`);
  }

  /** Only used on the single shared instance (BREAKER_ID): when a provider may be tried again. */
  breakerGet(name: string): number {
    return this.ctx.storage.sql.exec<{ until: number }>(`SELECT until FROM breaker WHERE name = ?`, name).toArray()[0]?.until ?? 0;
  }

  breakerSet(name: string, until: number): void {
    this.ctx.storage.sql.exec(
      `INSERT INTO breaker (name, until) VALUES (?, ?) ON CONFLICT(name) DO UPDATE SET until = excluded.until`,
      name,
      until,
    );
  }

  consume(kind: QuotaKind, limit: number): QuotaResult {
    const now = new Date();
    const day = utcDay(now);
    const sql = this.ctx.storage.sql;
    // Keep only the last week of rows.
    sql.exec(`DELETE FROM usage WHERE day < ?`, utcDay(new Date(now.getTime() - 7 * 864e5)));
    const row = sql.exec<{ n: number }>(`SELECT n FROM usage WHERE day = ? AND kind = ?`, day, kind).toArray()[0];
    const used = row?.n ?? 0;
    const resetsAt = nextUtcMidnight(now);
    if (used >= limit) return { allowed: false, used, limit, resetsAt };
    sql.exec(
      `INSERT INTO usage (day, kind, n) VALUES (?, ?, 1)
       ON CONFLICT(day, kind) DO UPDATE SET n = n + 1`,
      day,
      kind,
    );
    return { allowed: true, used: used + 1, limit, resetsAt };
  }
}

export const BREAKER_ID = '__breaker__';

export function durableBreakerStore(ns: DurableObjectNamespace<QuotaCounter>) {
  const stub = () => ns.get(ns.idFromName(BREAKER_ID));
  return {
    get: (name: string) => stub().breakerGet(name) as Promise<number>,
    set: (name: string, until: number) => stub().breakerSet(name, until) as Promise<void>,
  };
}

export function durableQuota(ns: DurableObjectNamespace<QuotaCounter>): Quota {
  return {
    consume: (uid, kind, limit) => ns.get(ns.idFromName(uid)).consume(kind, limit),
  };
}
