import { readFileSync } from 'node:fs';
import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  getDocs,
  writeBatch,
  serverTimestamp,
  Timestamp,
} from 'firebase/firestore';

let env;

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-mindmate',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});
afterAll(async () => env?.cleanup());
beforeEach(async () => env.clearFirestore());

const alice = () => env.authenticatedContext('alice').firestore();
const bob = () => env.authenticatedContext('bob').firestore();
const anon = () => env.unauthenticatedContext().firestore();

const checkin = (over = {}) => ({
  mood: 3,
  energy: 4,
  sleepHours: 7.5,
  tags: ['exams'],
  note: 'ok-ish day',
  source: 'tap',
  createdAt: Timestamp.now(),
  ...over,
});

describe('profile', () => {
  test('owner can write and read their profile', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice'), { name: 'Alice' }));
    await assertSucceeds(getDoc(doc(alice(), 'users/alice')));
  });
  test('another user cannot read it', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'users/alice'), { name: 'Alice' }));
    await assertFails(getDoc(doc(bob(), 'users/alice')));
  });
  test('a name is at most 40 characters, in both fields', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice'), { name: 'a'.repeat(40), username: 'b'.repeat(40) }));
    await assertFails(setDoc(doc(alice(), 'users/alice'), { name: 'a'.repeat(41) }));
    await assertFails(setDoc(doc(alice(), 'users/alice'), { username: 'b'.repeat(41) }));
    await assertFails(setDoc(doc(alice(), 'users/alice'), { name: 12345 }));
  });
  test('signed-out visitors get nothing', async () => {
    await assertFails(getDoc(doc(anon(), 'users/alice')));
    await assertFails(setDoc(doc(anon(), 'users/alice'), { name: 'x' }));
  });
});

describe('check-ins', () => {
  test('valid check-in is accepted', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin()));
  });
  test('mood outside 1-5 is rejected', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin({ mood: 9 })));
  });
  test('id must be a date', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/checkins/today'), checkin()));
  });
  test('unknown fields are rejected', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin({ hack: true })));
  });
  test('sleep over 24 hours is rejected', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin({ sleepHours: 30 })));
  });
  test('source must be tap or voice', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin({ source: 'api' })));
  });
  test('nobody else can write into your check-ins', async () => {
    await assertFails(setDoc(doc(bob(), 'users/alice/checkins/2026-12-08'), checkin()));
  });
});

describe('screenings', () => {
  const phq = (answers, over = {}) => ({
    instrument: 'PHQ9',
    answers,
    score: answers.reduce((a, b) => a + b, 0),
    severity: 'mild',
    takenAt: serverTimestamp(),
    ...over,
  });
  test('a correctly scored PHQ-9 is accepted', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/screenings/s1'), phq([1, 1, 0, 2, 1, 0, 0, 1, 0])));
  });
  test('a score that does not match the answers is rejected', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/screenings/s1'),
      phq([1, 1, 0, 2, 1, 0, 0, 1, 0], { score: 2 })));
  });
  test('PHQ-9 needs exactly 9 answers', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/screenings/s1'), phq([1, 1, 0, 2, 1, 0, 0])));
  });
  test('answers must be 0-3', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/screenings/s1'), phq([4, 1, 0, 2, 1, 0, 0, 1, 0])));
  });
  test('GAD-7 with 7 answers is accepted', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/screenings/g1'), {
      instrument: 'GAD7', answers: [0, 1, 2, 3, 0, 1, 2], score: 9,
      severity: 'mild', takenAt: serverTimestamp(),
    }));
  });
  test('results cannot be edited afterwards', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/screenings/s1'), phq([0, 0, 0, 0, 0, 0, 0, 0, 0])));
    await assertFails(updateDoc(doc(alice(), 'users/alice/screenings/s1'), { severity: 'none' }));
  });
});

describe('signals', () => {
  test('owner can record a signal and only change the response', async () => {
    const ref = doc(alice(), 'users/alice/signals/x');
    await assertSucceeds(setDoc(ref, {
      kind: 'drift', level: 'gentle', reason: 'mood below usual 6 of 7 days',
      createdAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(ref, { response: 'helpful' }));
    await assertFails(updateDoc(ref, { level: 'crisis' }));
  });
});

describe('companion messages', () => {
  test('messages are append-only', async () => {
    const ref = doc(alice(), 'users/alice/chats/c1/messages/m1');
    await assertSucceeds(setDoc(ref, { role: 'user', text: 'hi', createdAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { text: 'edited' }));
  });
  test('role must be user or assistant', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/chats/c1/messages/m1'),
      { role: 'system', text: 'x', createdAt: serverTimestamp() }));
  });
});

describe('trusted circle', () => {
  test('channel must be whatsapp or sms', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/circle/p1'), { name: 'Didi', channel: 'whatsapp' }));
    await assertFails(setDoc(doc(alice(), 'users/alice/circle/p2'), { name: 'X', channel: 'email' }));
  });
});

describe('practice sessions', () => {
  test('change after a practice is -1, 0 or 1', async () => {
    const col = 'users/alice/sessions';
    const base = { tool: 'calm_sigh', seconds: 180, createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(alice(), `${col}/a`), { ...base, change: 1, moodBefore: 3 }));
    await assertSucceeds(setDoc(doc(alice(), `${col}/b`), { ...base, change: -1 }));
    await assertSucceeds(setDoc(doc(alice(), `${col}/c`), base));
    await assertFails(setDoc(doc(alice(), `${col}/d`), { ...base, change: 2 }));
    await assertFails(setDoc(doc(alice(), `${col}/e`), { ...base, change: 'better' }));
    await assertFails(setDoc(doc(bob(), `${col}/f`), { ...base, change: 1 }));
  });
});

describe('journal', () => {
  const entry = (over = {}) => ({
    text: 'A quiet day.',
    day: '2026-12-09',
    createdAt: Timestamp.fromMillis(1796800000000),
    ...over,
  });

  test('the owner can write, read and delete an entry', async () => {
    const ref = doc(alice(), 'users/alice/journal/j1');
    await assertSucceeds(setDoc(ref, entry()));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(deleteDoc(ref));
  });

  test('an undo can put an entry back with its original time', async () => {
    const ref = doc(alice(), 'users/alice/journal/j1');
    await assertSucceeds(setDoc(ref, entry()));
    await assertSucceeds(deleteDoc(ref));
    await assertSucceeds(setDoc(ref, entry()));
  });

  test('another user cannot read or write it', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), 'users/alice/journal/j1'), entry()),
    );
    await assertFails(getDoc(doc(bob(), 'users/alice/journal/j1')));
    await assertFails(
      setDoc(doc(bob(), 'users/alice/journal/j2'), entry()),
    );
    await assertFails(getDocs(collection(bob(), 'users/alice/journal')));
  });

  test('signed-out visitors are refused', async () => {
    await assertFails(
      setDoc(doc(anon(), 'users/alice/journal/j1'), entry()),
    );
  });

  test('unknown fields are rejected', async () => {
    await assertFails(
      setDoc(doc(alice(), 'users/alice/journal/j1'), entry({ mood: 5 })),
    );
  });

  const page = (over = {}) =>
    entry({
      title: 'For Maa',
      kind: 'poem',
      font: 'poem',
      size: 2,
      align: 'center',
      paper: 'moon',
      spacing: 2,
      pinned: true,
      updatedAt: Timestamp.fromMillis(1796900000000),
      ...over,
    });

  test('a page with a title, purpose and look can be saved and edited', async () => {
    const ref = doc(alice(), 'users/alice/journal/j1');
    await assertSucceeds(setDoc(ref, page()));
    await assertSucceeds(setDoc(ref, page({ pinned: false, text: 'Edited.' })));
  });

  test('the look must be one the app can show', async () => {
    const ref = doc(alice(), 'users/alice/journal/j1');
    await assertFails(setDoc(ref, page({ align: 'right' })));
    await assertFails(setDoc(ref, page({ size: 4 })));
    await assertFails(setDoc(ref, page({ size: 'big' })));
    await assertFails(setDoc(ref, page({ spacing: 3 })));
    await assertFails(setDoc(ref, page({ pinned: 'yes' })));
  });

  test('a title is limited to 120 characters', async () => {
    const ref = doc(alice(), 'users/alice/journal/j1');
    await assertSucceeds(setDoc(ref, page({ title: 'a'.repeat(120) })));
    await assertFails(setDoc(ref, page({ title: 'a'.repeat(121) })));
  });

  test('text is limited to 10000 characters', async () => {
    await assertSucceeds(
      setDoc(
        doc(alice(), 'users/alice/journal/j1'),
        entry({ text: 'a'.repeat(10000) }),
      ),
    );
    await assertFails(
      setDoc(
        doc(alice(), 'users/alice/journal/j2'),
        entry({ text: 'a'.repeat(10001) }),
      ),
    );
  });
});

describe('planner (tasks and daily priority)', () => {
  const planner = (over = {}) => ({
    items: [{ text: 'Read', done: false }],
    priority: 'Finish the report',
    ...over,
  });
  const path = 'users/alice/planner/tasks';

  test('the owner can write, read, change and delete it', async () => {
    const ref = doc(alice(), path);
    await assertSucceeds(setDoc(ref, planner()));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(setDoc(ref, planner({ items: [] })));
    await assertSucceeds(deleteDoc(ref));
  });

  test('the priority is optional', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), path), { items: [{ text: 'Read', done: true }] }),
    );
  });

  test('another user cannot read or write it', async () => {
    await assertSucceeds(setDoc(doc(alice(), path), planner()));
    await assertFails(getDoc(doc(bob(), path)));
    await assertFails(setDoc(doc(bob(), path), planner()));
  });

  test('signed-out visitors are refused', async () => {
    await assertFails(setDoc(doc(anon(), path), planner()));
  });

  test('only the one document named tasks is allowed', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/planner/other'), planner()));
  });

  test('unknown fields are rejected', async () => {
    await assertFails(setDoc(doc(alice(), path), planner({ extra: 1 })));
  });

  test('items must be a list of at most 200 tasks', async () => {
    const task = { text: 'x', done: false };
    await assertSucceeds(
      setDoc(doc(alice(), path), planner({ items: Array(200).fill(task) })),
    );
    await assertFails(
      setDoc(doc(alice(), path), planner({ items: Array(201).fill(task) })),
    );
    await assertFails(setDoc(doc(alice(), path), planner({ items: 'nope' })));
    await assertFails(setDoc(doc(alice(), path), planner({ items: ['text'] })));
  });

  test('the priority is limited to 200 characters', async () => {
    await assertSucceeds(
      setDoc(doc(alice(), path), planner({ priority: 'a'.repeat(200) })),
    );
    await assertFails(
      setDoc(doc(alice(), path), planner({ priority: 'a'.repeat(201) })),
    );
    await assertFails(setDoc(doc(alice(), path), planner({ priority: 5 })));
  });
});

describe('server-only data', () => {
  test('share links are invisible to every client', async () => {
    await assertFails(getDoc(doc(alice(), 'shareLinks/abc')));
    await assertFails(setDoc(doc(alice(), 'shareLinks/abc'), { owner: 'alice' }));
  });
  test('unknown collections are denied', async () => {
    await assertFails(setDoc(doc(alice(), 'anything/else'), { a: 1 }));
  });
  test('owner can delete their own data', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/checkins/2026-12-08'), checkin()));
    await assertSucceeds(deleteDoc(doc(alice(), 'users/alice/checkins/2026-12-08')));
  });
});

// Mirrors the writes the shipped app makes today (lib/services/firebase,
// lib/controllers/chat_controller.dart). If these fail, deploying the rules
// would break a working screen.
describe('current app writes', () => {
  test('sign-up and onboarding profile writes', async () => {
    const ref = doc(alice(), 'users/alice');
    await assertSucceeds(setDoc(ref, { uid: 'alice', email: 'a@x.in', timestamp: Timestamp.now() }));
    await assertSucceeds(updateDoc(ref, {
      name: 'A', surname: 'B', phone: '9000000000', gender: 'Male', dob: '1 May 2000',
      timestamp: Timestamp.now(),
    }));
    await assertSucceeds(updateDoc(ref, { username: 'calm-river' }));
    await assertSucceeds(getDoc(ref));
  });

  test('chat session and messages as the app writes them', async () => {
    const session = doc(alice(), 'users/alice/chats/s1');
    await assertSucceeds(setDoc(session, { createdAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/chats/s1/messages/m1'), {
      role: 'user', text: 'rough day', risk: 'none', createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/chats/s1/messages/m2'), {
      role: 'assistant', text: 'I hear you.', risk: 'crisis', createdAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(session, { updatedAt: serverTimestamp() }));
  });

  test('nobody else can read or write that chat', async () => {
    await assertFails(getDoc(doc(bob(), 'users/alice/chats/s1')));
    await assertFails(setDoc(doc(bob(), 'users/alice/chats/s1/messages/m3'), {
      role: 'user', text: 'x', risk: 'none', createdAt: serverTimestamp(),
    }));
  });

  test('a client-chosen timestamp is rejected', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/chats/s1/messages/m4'), {
      role: 'user', text: 'x', risk: 'none', createdAt: Timestamp.fromMillis(0),
    }));
  });

  test('leftover top-level collections are closed', async () => {
    await assertFails(getDoc(doc(alice(), 'journalEntries/any')));
    await assertFails(getDoc(doc(alice(), 'name/any')));
  });
});

describe('export and delete account', () => {
  const owned = [
    'users/alice',
    'users/alice/checkins/2026-12-01',
    'users/alice/screenings/s1',
    'users/alice/signals/g1',
    'users/alice/circle/c1',
    'users/alice/steps/t1',
    'users/alice/sessions/z1',
    'users/alice/journal/j1',
    'users/alice/planner/tasks',
    'users/alice/safety/plan',
    'users/alice/chats/s1',
    'users/alice/chats/s1/messages/m1',
  ];
  const collections = [
    'users/alice/checkins', 'users/alice/screenings', 'users/alice/signals',
    'users/alice/circle', 'users/alice/steps', 'users/alice/sessions',
    'users/alice/journal', 'users/alice/planner', 'users/alice/safety',
    'users/alice/chats',
    'users/alice/chats/s1/messages',
  ];

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      for (const path of owned) {
        await setDoc(doc(ctx.firestore(), path), { seeded: true });
      }
    });
  });

  test('the owner can list every collection (export)', async () => {
    for (const path of collections) {
      await assertSucceeds(getDocs(collection(alice(), path)));
    }
  });

  test('nobody else can list any of them', async () => {
    for (const path of collections) {
      await assertFails(getDocs(collection(bob(), path)));
    }
  });

  test('the owner can delete everything in one batch (erase)', async () => {
    const db = alice();
    const batch = writeBatch(db);
    for (const path of owned) batch.delete(doc(db, path));
    await assertSucceeds(batch.commit());
  });

  test('nobody else can delete the owner\'s data', async () => {
    for (const path of owned) {
      await assertFails(deleteDoc(doc(bob(), path)));
    }
  });
});
