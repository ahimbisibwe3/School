import test from 'node:test';
import assert from 'node:assert/strict';
import { classworkRoute, performance } from '../src/classwork.js';

const docs = {
  'tutors/t1': { status: 'active', name: 'Tutor One' },
  'tutor_assignments/t1_s1': {},
  'classwork/a': { tutorId: 't2', subjectId: 's1', marks: {}, outOf: 10 },
};
const tools = {
  verifyIdTokenClaims: async () => ({ sub: 't1' }),
  read: async (_, path) => docs[path] ?? null,
};
const post = (body) => new Request('https://x/classwork', {
  method: 'POST', headers: { Authorization: 'Bearer t' }, body: JSON.stringify(body),
});

test('half the total is a pass, and only percentages come out', () => {
  assert.deepEqual(performance({ outOf: 10, marks: { a: 5, b: 4 } }), { passed: 50, failed: 50 });
  assert.equal(performance({ outOf: 10, marks: {} }), null);
});

test('a tutor cannot change another tutor\'s work', async () => {
  await assert.rejects(
    classworkRoute(post({ action: 'publish', id: 'a' }), {}, '/classwork', tools),
    { status: 403 });
});
