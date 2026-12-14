// Parts of the day, from shared/time/day_parts.json (the app reads the same
// file's rules; both have tests against it).
import shared from '../../../shared/time/day_parts.json';

export type DayPartId = 'smallHours' | 'dawn' | 'morning' | 'afternoon' | 'evening' | 'lateEvening' | 'night';

interface PartDef {
  id: DayPartId;
  from: number;
  label: string;
}

const PARTS = (shared.parts as PartDef[]).slice().sort((a, b) => a.from - b.from);

/** The phone's clock as the app reports it. */
export interface LocalTime {
  hour: number;
  minute: number;
  /** 1 = Monday … 7 = Sunday. */
  weekday: number;
}

export function dayPartOf(t: Pick<LocalTime, 'hour' | 'minute'>): PartDef {
  const minutes = t.hour * 60 + t.minute;
  let found = PARTS[0];
  for (const p of PARTS) if (minutes >= p.from) found = p;
  return found;
}

const WEEKDAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/** What the model is told about the time, and how to treat it. */
export function timeBlock(t?: LocalTime): string {
  if (!t) return '';
  const part = dayPartOf(t);
  const hh = String(t.hour).padStart(2, '0');
  const mm = String(t.minute).padStart(2, '0');
  const late = part.id === 'night' || part.id === 'smallHours' || part.id === 'lateEvening';
  return (
    `\n\nBackground only: the person's phone clock says ${hh}:${mm} on ${WEEKDAYS[t.weekday - 1]} (${part.label}). ` +
    'Let it quietly shape what you suggest' +
    (late ? ': slower, calmer and wind-down things rather than anything energetic. ' : ': a fresh start in the morning, a short reset in the day. ') +
    'Never comment on the hour, never tell them to go to bed or get up, and never say you can see their clock unless they bring it up first. ' +
    'If they mention a different time or day, believe them (they may be travelling, or their phone clock may be off) and never correct them.'
  );
}
