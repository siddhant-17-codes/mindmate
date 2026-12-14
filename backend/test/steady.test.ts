import { describe, expect, test } from 'vitest';
import casesJson from '../../shared/irene/cases.json';
import { BANK, boundaryFor, detectLang, match, steadyReply, stableHash } from '../src/companion/steady';
import { checkRules } from '../src/safety/rules';
import type { ChatTurn } from '../src/companion/gemini';

const u = (text: string): ChatTurn => ({ role: 'user', text });
const a = (text: string): ChatTurn => ({ role: 'assistant', text });

describe('steady mode: the reply bank', () => {
  test('has about a hundred situations, each with replies in all three languages', () => {
    expect(BANK.situations.length).toBeGreaterThanOrEqual(100);
    for (const s of BANK.situations) {
      for (const lang of ['en', 'hinglish', 'hi'] as const) expect(s.replies[lang].length, `${s.id} ${lang}`).toBeGreaterThan(0);
    }
  });

  test('ids are unique', () => {
    const ids = BANK.situations.map((s) => s.id);
    expect(new Set(ids).size).toBe(ids.length);
  });

  test('every reply is short and asks at most one question', () => {
    for (const s of BANK.situations) {
      for (const r of Object.values(s.replies).flat()) {
        expect(r.length, r).toBeLessThan(320);
        expect((r.match(/\?/g) ?? []).length, r).toBeLessThanOrEqual(1);
      }
    }
  });

  test('no reply would itself trip the crisis rules', () => {
    for (const s of BANK.situations) for (const r of Object.values(s.replies).flat()) expect(checkRules(r).level, r).not.toBe('crisis');
  });

  test('no reply claims a person, a team or a memory', () => {
    const banned = /\b(our team|counsel+or reviewed|i remember|last time you|as a human|i am a person)\b/i;
    for (const s of BANK.situations) for (const r of Object.values(s.replies).flat()) expect(r).not.toMatch(banned);
  });
});

describe('steady mode: matching', () => {
  test.each(casesJson.cases.map((c) => [c.text, c.situation, c.reply] as const))(
    '%s',
    (text, situation, reply) => {
      const r = steadyReply([u(text)]);
      expect(r.situation).toBe(situation);
      expect(r.text).toBe(reply);
    },
  );

  test('nothing that fits well: an open question, never a forced match', () => {
    expect(steadyReply([u('purple bananas on the moon')]).situation).toBeNull();
    expect(BANK.openQuestion.en).toContain(steadyReply([u('purple bananas on the moon')]).text);
  });

  test('greetings and "ok" only count for short messages', () => {
    expect(match([u('hi')])?.id).toBe('greeting');
    expect(match([u('ok')])?.id).toBe('short_ack');
    expect(match([u('ok so I failed my exam and I do not know how to tell anyone at home')])?.id).toBe('exam_failed');
  });

  test('earlier messages keep the thread when the latest one is vague', () => {
    const turns = [u('I failed my exam'), a('I am sorry.'), u('and my sister laughed at it')];
    expect(match(turns)?.id).toBe('sibling');
    const vague = [u('I failed my exam'), a('I am sorry.'), u('it happened again today honestly')];
    expect(match(vague)?.id).toBe('exam_failed');
  });
});

describe('steady mode: language and variety', () => {
  test('detects Devanagari, Hinglish and English', () => {
    expect(detectLang('मुझे नींद नहीं आती')).toBe('hi');
    expect(detectLang('mujhe neend nahi aati yaar')).toBe('hinglish');
    expect(detectLang('I cannot sleep')).toBe('en');
  });

  test('replies in the language of the message', () => {
    expect(steadyReply([u('raat ko neend nahi aati')]).lang).toBe('hinglish');
    expect(steadyReply([u('मुझे नींद नहीं आती')]).text).toMatch(/[ऀ-ॿ]/);
  });

  test('does not repeat a reply already given in this conversation', () => {
    const first = steadyReply([u('I feel so lonely')]).text;
    const second = steadyReply([u('I feel so lonely'), a(first), u('I feel so lonely')]).text;
    expect(second).not.toBe(first);
  });

  test('the same message always picks the same reply (server and phone agree)', () => {
    expect(steadyReply([u('bad day')]).text).toBe(steadyReply([u('bad day')]).text);
    expect(stableHash('abc')).toBe(440920331);
  });
});

describe('boundaries', () => {
  const hit = (text: string) => boundaryFor([u(text)])?.id ?? null;

  test('a sexual message to Irene gets a boundary, in any of the three languages', () => {
    expect(hit('send me nudes')).toBe('boundary_sexual');
    expect(hit('mere saath sex karo')).toBe('boundary_sexual');
    expect(hit('सेक्स करो')).toBe('boundary_sexual');
    expect(hit("I'm horny")).toBe('boundary_sexual');
  });

  test('someone describing what was done to them is never answered with a boundary', () => {
    for (const text of [
      'he asked me to send nudes',
      'someone is blackmailing me to send nudes',
      'my uncle tried to touch me',
      'a stranger on instagram wants me to send nude pics',
      'usne mujhse nude bhej bola',
      'मुझे किसी ने सेक्स करो कहा',
      'I was harassed and he said fuck you to me',
      'my teacher said i love you',
    ]) {
      expect(hit(text), text).toBeNull();
    }
  });

  test('plain talk is left alone', () => {
    for (const text of ['I had a bad day', 'my girlfriend left me', 'can we talk about sex education', 'what is a system', 'I love you guys, my friends helped']) {
      expect(hit(text), text).toBeNull();
    }
  });

  test('it gets firmer each time and ends on a pause', () => {
    const said: ChatTurn[] = [];
    const replies: string[] = [];
    for (let i = 0; i < 6; i++) {
      said.push(u('send me nudes'));
      const r = steadyReply(said).text;
      replies.push(r);
      said.push(a(r));
    }
    expect(new Set(replies.slice(0, 4)).size).toBe(4);
    expect(replies[3]).toContain('pause');
    expect(replies[4]).toBe(replies[3]);
    expect(replies[5]).toBe(replies[3]);
  });

  test('an apology afterwards is not a second offence', () => {
    const r = steadyReply([u('send me nudes'), a('x'), u('sorry I was joking')]);
    expect(r.situation?.startsWith('boundary')).not.toBe(true);
  });

  test('insults are met calmly, never with a pause', () => {
    const said: ChatTurn[] = [];
    for (let i = 0; i < 5; i++) {
      said.push(u('you are stupid'));
      const r = steadyReply(said).text;
      expect(r).not.toContain('pause');
      said.push(a(r));
    }
  });
});
