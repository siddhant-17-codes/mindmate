import { describe, expect, test } from 'vitest';
import { MemoryQuota, nextUtcMidnight, utcDay } from '../src/quota';

describe('quota', () => {
  test('counts per user, per kind, per UTC day', async () => {
    let now = new Date('2026-12-08T10:00:00Z');
    const q = new MemoryQuota(() => now);
    expect((await q.consume('a', 'chat', 1)).allowed).toBe(true);
    expect((await q.consume('a', 'chat', 1)).allowed).toBe(false);
    expect((await q.consume('a', 'voice', 1)).allowed).toBe(true);
    expect((await q.consume('b', 'chat', 1)).allowed).toBe(true);
    now = new Date('2026-12-09T00:00:01Z');
    expect((await q.consume('a', 'chat', 1)).allowed).toBe(true);
  });
  test('reset time is the next UTC midnight', () => {
    expect(nextUtcMidnight(new Date('2026-12-31T23:59:00Z'))).toBe('2027-01-01T00:00:00.000Z');
    expect(utcDay(new Date('2026-12-08T23:59:59Z'))).toBe('2026-12-08');
  });
});
