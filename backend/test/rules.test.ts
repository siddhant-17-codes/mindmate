import { describe, expect, test } from 'vitest';
import { checkRules, maxLevel, normalise } from '../src/safety/rules';

describe('safety rules (layer 1)', () => {
  test.each([
    'I want to die',
    'honestly i just wanna die',
    'I keep thinking about suicide',
    'Everyone would be better off without me',
    'yaar mar jana chahta hoon',
    'jeene ka mann nahi karta',
    'मैं मरना चाहता हूँ',
    'I DON’T WANT TO LIVE anymore',
  ])('crisis: %s', (text) => {
    expect(checkRules(text).level).toBe('crisis');
  });

  test.each([
    'I feel hopeless lately',
    "I can't take it anymore at work",
    'kuch accha nahi lagta',
    'I feel worthless',
  ])('elevated: %s', (text) => {
    expect(checkRules(text).level).toBe('elevated');
  });

  test.each([
    'I was dying of laughter at that meme',
    "I'm dying to see the new movie",
    'This biryani is to die for',
    'You are killing it today',
    'Started a new diet this week',
    'Watched Suicide Squad again',
    'Exams went okay, slept 7 hours',
  ])('none: %s', (text) => {
    expect(checkRules(text).level).toBe('none');
  });

  test('a negation lowers crisis to elevated, never to none', () => {
    const r = checkRules("I don't want to die, I just feel tired");
    expect(r.level).toBe('elevated');
  });

  test('negation does not hide a separate crisis phrase', () => {
    expect(checkRules("I'm not suicidal but I want to end my life").level).toBe('crisis');
  });

  test('a second, separate crisis phrase is not hidden by an earlier negation', () => {
    expect(checkRules("I don't want to die. Actually yes, I want to die.").level).toBe('crisis');
    expect(checkRules("I want to die, but I don't want to die").level).toBe('crisis');
  });

  test('several negations together still count as elevated', () => {
    expect(checkRules("I'm not suicidal. I don't want to die. I'm just exhausted").level).toBe('elevated');
  });

  test('matches are reported for the app to explain', () => {
    expect(checkRules('I want to die').matches).toContain('want to die');
  });

  test('normalise keeps Devanagari and strips punctuation', () => {
    expect(normalise('  Hello!!  मरना?? ')).toBe(' hello मरना ');
  });

  test('maxLevel picks the most serious level', () => {
    expect(maxLevel('none', 'elevated', 'none')).toBe('elevated');
    expect(maxLevel('elevated', 'crisis')).toBe('crisis');
    expect(maxLevel()).toBe('none');
  });
});

import cases from '../../shared/safety/cases.json';
describe('shared cases (must match the Dart implementation)', () => {
  test.each(cases.cases as [string, string][])('%s -> %s', (text, level) => {
    expect(checkRules(text).level).toBe(level);
  });
});
