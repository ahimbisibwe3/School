import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { askQuestion, DAILY_QUESTIONS, questionPhoto } from '../src/questions.js';

const env = { FIREBASE_PROJECT_ID: 'test-project' };
const later = () => Math.floor(Date.now() / 1000) + 600;

function world() {
  const store = new Map(Object.entries({
    'student_links/s-uid': { studentId: 's1', admissionNumber: 'ABC/1', admissionKey: 'ABC_1' },
    'students/s1': { name: 'Mary Banda', status: 'active', programType: 'nursing' },
    'subjects/anat': { name: 'Anatomy', programType: 'nursing' },
    'subjects/other': { name: 'Midwifery', programType: 'midwifery' },
    'content_items/f1': { subjectId: 'anat', fileName: 'bones.pdf', topic: 'Bones', isArchived: false },
    'content_items/old': { subjectId: 'anat', fileName: 'old.pdf', isArchived: true },
    'content_items/f2': { subjectId: 'other', fileName: 'x.pdf', isArchived: false },
    'tutors/t1': { status: 'active' },
    'tutors/t2': { status: 'active' },
    'tutor_assignments/t1_anat': { tutorId: 't1', subjectId: 'anat' },
    'tutor_assignments/t2_anat': { tutorId: 't2', subjectId: 'anat', topics: ['Blood'] },
    'student_profiles/ABC_1': { photo: new Uint8Array([1, 2, 3]) },
  }));
  const state = { claims: { sub: 's-uid', email_verified: true, pinUntil: later() } };
  const pushed = [];
  const tools = {
    verifyIdTokenClaims: async () => state.claims,
    read: async (_e, path) => store.get(path) ?? null,
    createDocument: async (_e, c, id, data) => { store.set(`${c}/${id}`, data); return true; },
    deleteDocument: async (_e, path) => { store.delete(path); },
    increment: async (_e, path, field, by) => {
      const next = (store.get(path)?.[field] || 0) + by;
      store.set(path, { [field]: next });
      return next;
    },
    query: async (_e, parent, q) => {
      if (parent) return [{ id: 'd', token: `token-of${parent}` }];
      const { field, value } = q.where.fieldFilter;
      return [...store.entries()]
        .filter(([p, d]) => p.startsWith(`${q.from[0].collectionId}/`)
          && d[field.fieldPath] === value.stringValue)
        .map(([p, d]) => ({ id: p.split('/')[1], ...d }));
    },
    sendPush: async (_e, token, notice) => { pushed.push({ token, notice }); return {}; },
  };
  const questions = () => [...store.entries()]
    .filter(([p]) => p.startsWith('student_questions/'));
  return { store, state, tools, pushed, questions };
}

const request = (body) => new Request('https://worker.example/questions', {
  method: body ? 'POST' : 'GET',
  headers: { Authorization: 'Bearer token' },
  body: body && JSON.stringify(body),
});
const ask = (w, body = { itemId: 'f1', text: ' Why? ' }) =>
  askQuestion(request(body), env, w.tools);
const fails = (promise, status) => assert.rejects(promise, (e) => e.status === status);

describe('student questions', () => {
  it('takes names, subject and topic from the records', async () => {
    const w = world();
    await ask(w, { itemId: 'f1', text: ' Why? ', studentName: 'Fake', subjectId: 'other' });
    const [[, q]] = w.questions();
    assert.equal(q.studentName, 'Mary Banda');
    assert.equal(q.subjectId, 'anat');
    assert.equal(q.topic, 'Bones');
    assert.equal(q.text, 'Why?');
    assert.equal(q.removed, false);
  });

  it('alerts only tutors who cover the topic, without the question', async () => {
    const w = world();
    await ask(w);
    assert.deepEqual(w.pushed.map((p) => p.token), ['token-of/notification_devices/t1']);
    assert.doesNotMatch(w.pushed[0].notice.body, /Mary|Why/);
  });

  it('refuses no link, a bad file and bad text', async () => {
    const w = world();
    for (const itemId of ['old', 'f2', 'none', 'a/b']) await fails(ask(w, { itemId, text: 'x' }), 404);
    for (const text of ['', '  ', 'x'.repeat(501)]) await fails(ask(w, { itemId: 'f1', text }), 400);
    w.state.claims = { sub: 'nobody', pinUntil: later() };
    await fails(ask(w), 403);
    assert.equal(w.questions().length, 0);
  });

  it('stops at the daily limit', async () => {
    const w = world();
    for (let i = 0; i < DAILY_QUESTIONS; i++) await ask(w);
    await fails(ask(w), 429);
    assert.equal(w.questions().length, DAILY_QUESTIONS);
  });

  it('shows the photo only to a tutor who may answer', async () => {
    const w = world();
    const { id } = await (await ask(w)).json();
    const photo = (uid, qid = id) => {
      w.state.claims = { sub: uid };
      return questionPhoto(request(), env, w.tools, qid);
    };
    assert.equal((await (await photo('t1')).arrayBuffer()).byteLength, 3);
    await fails(photo('t2'), 403);
    await fails(photo('s-uid'), 403);
    await fails(photo('t1', 'none'), 403);
    w.store.get(`student_questions/${id}`).removed = true;
    await fails(photo('t1'), 403);
  });
});
