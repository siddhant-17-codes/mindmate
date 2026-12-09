// Per-request stopwatch. It answers one question: where do the seconds go?
// Only step names and milliseconds are ever recorded: never user text.

export type Now = () => number;

export class Timer {
  private last: number;
  private readonly start: number;
  private readonly durations: Record<string, number> = {};

  constructor(private readonly now: Now = Date.now) {
    this.start = this.last = now();
  }

  /** Ends the current step: the time since the previous mark is `name`. */
  mark(name: string): void {
    const t = this.now();
    this.durations[name] = (this.durations[name] ?? 0) + (t - this.last);
    this.last = t;
  }

  steps(): Record<string, number> {
    return { ...this.durations };
  }

  total(): number {
    return this.now() - this.start;
  }

  /** The `Server-Timing` header: visible in browser dev tools and curl -i. */
  serverTiming(): string {
    return Object.entries(this.durations)
      .map(([name, ms]) => `${name};dur=${ms}`)
      .join(', ');
  }
}
