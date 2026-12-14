import { describe, expect, it } from 'vitest';
import shared from '../../shared/time/day_parts.json';
import { dayPartOf, timeBlock } from '../src/companion/daypart';
import { contextBlock } from '../src/companion/prompt';
import { CATALOGUE, choicesFor, retrieve } from '../src/companion/suggest';
import type { ChatTurn } from '../src/companion/gemini';

const at = (hour: number, minute = 0) => dayPartOf({ hour, minute }).id;
const said = (text: string): ChatTurn[] => [{ role: 'user', text }];

describe('day parts', () => {
  it('follow the shared table at every boundary', () => {
    for (const p of shared.parts) {
      expect(at(Math.floor(p.from / 60), p.from % 60)).toBe(p.id);
      if (p.from > 0) expect(at(Math.floor((p.from - 1) / 60), (p.from - 1) % 60)).not.toBe(p.id);
    }
    expect(at(23, 59)).toBe('night');
    expect(at(0, 0)).toBe('smallHours');
  });

  it('name the late hours as the app does', () => {
    expect([at(2), at(4), at(9), at(13), at(18), at(21, 30), at(23)]).toEqual([
      'smallHours',
      'dawn',
      'morning',
      'afternoon',
      'evening',
      'lateEvening',
      'night',
    ]);
  });
});

describe('the time note for the model', () => {
  it('is background only and never corrects the person', () => {
    const note = timeBlock({ hour: 23, minute: 34, weekday: 1 });
    expect(note).toContain('23:34 on Monday');
    expect(note).toContain('Never comment on the hour');
    expect(note).toContain('never correct them');
  });

  it('leans calm late and fresh early', () => {
    expect(timeBlock({ hour: 2, minute: 0, weekday: 3 })).toContain('wind-down');
    expect(timeBlock({ hour: 8, minute: 0, weekday: 3 })).toContain('fresh start');
  });

  it('is absent without a clock', () => {
    expect(timeBlock(undefined)).toBe('');
    expect(contextBlock({ summary: 'x' })).not.toContain('phone clock');
  });

  it('is added to the context block', () => {
    expect(contextBlock({ local: { hour: 14, minute: 5, weekday: 5 } })).toContain('14:05 on Friday');
  });
});

describe('suggestions and the time of day', () => {
  const asked = [...said("I can't sleep"), { role: 'assistant', text: 'I hear you.' } as ChatTurn, ...said("still can't sleep")];

  it('boost a step that fits the hour', () => {
    const night = retrieve(asked, 3, 1, 'night').find((s) => s.item.id === 'cant_sleep')!;
    const noon = retrieve(asked, 3, 1, 'afternoon').find((s) => s.item.id === 'cant_sleep')!;
    expect(night.score).toBeGreaterThan(noon.score);
  });

  it('never invent a match from the hour alone', () => {
    expect(retrieve(said('hello there'), 3, 1, 'night')).toEqual([]);
  });

  it('keep a morning step out of the night, and a wind-down out of the morning', () => {
    const morning = CATALOGUE.find((s) => s.id === 'morning_flow')!;
    const wind = CATALOGUE.find((s) => s.id === 'wind_down')!;
    const text = [...morning.keywords, ...wind.keywords].join(' . ');
    const turns = [...said(text), { role: 'assistant', text: 'ok' } as ChatTurn, ...said(text)];
    const nightIds = choicesFor({ level: 'none', turns, shown: [], part: 'night' }, 0.5).map((s) => s.id);
    const morningIds = choicesFor({ level: 'none', turns, shown: [], part: 'morning' }, 0.5).map((s) => s.id);
    expect(nightIds).not.toContain('morning_flow');
    expect(morningIds).not.toContain('wind_down');
  });

  it('behave as before when the phone sends no clock', () => {
    expect(retrieve(asked).map((s) => s.item.id)).toEqual(retrieve(asked, 3, 1, undefined).map((s) => s.item.id));
  });
});
