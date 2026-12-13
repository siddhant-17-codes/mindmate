// Circuit breaker for the reply ladder. When a provider says its quota for the
// whole project is spent, later messages skip it until the breaker closes,
// instead of each one waiting for the same failure.

export interface Breaker {
  isOpen(name: string): Promise<boolean>;
  /** Keep [name] skipped for [ms] from now. */
  trip(name: string, ms: number): Promise<void>;
}

export class MemoryBreaker implements Breaker {
  private until = new Map<string, number>();
  constructor(private now: () => number = () => Date.now()) {}
  async isOpen(name: string) {
    return (this.until.get(name) ?? 0) > this.now();
  }
  async trip(name: string, ms: number) {
    this.until.set(name, this.now() + ms);
  }
}

/** Store with a short local cache, so most messages don't pay a round trip to check. */
export function cachedBreaker(
  store: { get(name: string): Promise<number>; set(name: string, until: number): Promise<void> },
  cacheMs = 30_000,
  now: () => number = () => Date.now(),
): Breaker {
  const cache = new Map<string, { until: number; checked: number }>();
  return {
    async isOpen(name) {
      const t = now();
      const hit = cache.get(name);
      if (hit && t - hit.checked < cacheMs) return hit.until > t;
      const until = await store.get(name).catch(() => 0);
      cache.set(name, { until, checked: t });
      return until > t;
    },
    async trip(name, ms) {
      const until = now() + ms;
      cache.set(name, { until, checked: now() });
      await store.set(name, until).catch(() => undefined);
    },
  };
}

export const TRIP_MS = {
  /** Gemini's free tier refills over the day; try again after a short pause. */
  gemini: 15 * 60_000,
  /** Workers AI's allowance resets at 00:00 UTC; a pause of an hour keeps retries rare. */
  workers: 60 * 60_000,
};
