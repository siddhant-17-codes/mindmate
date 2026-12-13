// Per-user daily quotas. The app depends on this small interface; production
// uses a SQLite-backed Durable Object (quota-do.ts) so counts are exact even
// under concurrent requests. Tests use the in-memory version below.

export type QuotaKind = 'chat' | 'voice' | 'safety' | 'report' | `model:${string}`;

export interface QuotaResult {
  allowed: boolean;
  used: number;
  limit: number;
  resetsAt: string; // ISO time of the next UTC midnight
}

export interface Quota {
  consume(uid: string, kind: QuotaKind, limit: number): Promise<QuotaResult>;
}

export function utcDay(now = new Date()): string {
  return now.toISOString().slice(0, 10);
}

export function nextUtcMidnight(now = new Date()): string {
  const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1));
  return d.toISOString();
}

export class MemoryQuota implements Quota {
  private counts = new Map<string, number>();
  constructor(private now: () => Date = () => new Date()) {}

  async consume(uid: string, kind: QuotaKind, limit: number): Promise<QuotaResult> {
    const now = this.now();
    const key = `${uid}:${kind}:${utcDay(now)}`;
    const used = this.counts.get(key) ?? 0;
    const resetsAt = nextUtcMidnight(now);
    if (used >= limit) return { allowed: false, used, limit, resetsAt };
    this.counts.set(key, used + 1);
    return { allowed: true, used: used + 1, limit, resetsAt };
  }
}
