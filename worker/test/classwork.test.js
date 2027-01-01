import test from 'node:test';
import assert from 'node:assert/strict';
import { classworkRoute, performance } from '../src/classwork.js';

const docs = {
  'staff/t1': { role: 'staffMember', roles: ['tutor'], status: 'active', name: 'Tutor One' },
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

test('a guardian sees their student\'s class work and the student\'s own mark', async () => {
  const gdocs = {
    'student_link_owners/K1': {},
    'students/s9': { admissionNumber: 'N9', programType: 'p', year: 1, semester: 1 },
  };
  const gtools = {
    verifyIdTokenClaims: async () => ({ sub: 'g', guardianOf: 'K1', guardianOfId: 's9' }),
    read: async (_, path) => gdocs[path] ?? null,
    query: async () => [
      { id: 'c1', title: 'Quiz', outOf: 10, programType: 'p', year: 1, semester: 1,
        published: true, share: '', marks: { N9: 7, N8: 3 }, createdAt: '2026-01-01' },
      { id: 'c2', title: 'Draft', outOf: 10, programType: 'p', year: 1, semester: 1,
        published: false, share: '', marks: { N9: 9 }, createdAt: '2026-01-02' },
    ],
  };
  const res = await classworkRoute(new Request('https://x/classwork/mine', {
    method: 'GET', headers: { Authorization: 'Bearer g' },
  }), {}, '/classwork/mine', gtools);
  const { items } = await res.json();
  assert.equal(items.find((i) => i.id === 'c1').mark, 7);
  assert.equal(items.find((i) => i.id === 'c2').mark, null);
  assert.equal(items.find((i) => i.id === 'c1').marks, undefined);
});
