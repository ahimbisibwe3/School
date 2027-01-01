import assert from 'node:assert/strict';
import { test } from 'node:test';
import { BLOCKED, guardianStudent, isTerminated, studentSession } from '../src/student_session.js';
import { guardianSession } from '../src/guardian_session.js';
import { KEY, NUMBER, env, post, world } from './_student_account_helpers.js';

test('a terminated course is one that is marked so, or archived and not moved', () => {
  assert.equal(isTerminated({ status: 'courseTerminated' }), true);
  assert.equal(isTerminated({ status: 'archived' }), true);
  assert.equal(isTerminated({ status: 'archived', movedTo: 'N2', movedToId: 's2' }), false);
  for (const status of ['active', 'retake', 'pushedBack', 'suspended', 'transferredOut', 'graduated']) {
    assert.equal(isTerminated({ status }), false);
  }
  assert.equal(isTerminated(null), false);
});

const claims = { sub: 'u-1', email_verified: true };
const link = { studentId: 's1', admissionNumber: 'N1', admissionKey: 'k1' };

test('a terminated student gets the blocked message from a session', async () => {
  const read = async () => ({ status: 'courseTerminated', admissionNumber: 'N1' });
  await assert.rejects(studentSession({}, claims, link, read), (e) => e.status === 403 && e.message === BLOCKED);
});

test('a live student still gets a session', async () => {
  const read = async () => ({ status: 'active', admissionNumber: 'N1' });
  const s = await studentSession({}, claims, link, read);
  assert.equal(s.student.status, 'active');
});

test('a guardian of a terminated student is blocked', async () => {
  const reads = {
    'student_link_owners/k1': { uid: 'u-1' },
    'students/s1': { status: 'archived', admissionNumber: 'N1' },
  };
  const read = async (_e, path) => reads[path] ?? null;
  await assert.rejects(
    guardianStudent({}, { sub: 'g_k1', guardianOf: 'k1', guardianOfId: 's1' }, read),
    (e) => e.status === 403 && e.message === BLOCKED,
  );
});

test('a guardian cannot start a session for a terminated student', async () => {
  const w = world();
  w.store.set(`student_link_owners/${KEY}`, { uid: 'u-1' });
  w.store.set('student_links/u-1', { studentId: 's1', admissionKey: KEY, loginEmail: 'adm@students.school.invalid' });
  w.store.set('students/s1', { ...w.store.get('students/s1'), status: 'courseTerminated' });
  w.tools.verifyPassword = async () => true;
  w.tools.customToken = async () => 'tok';
  await assert.rejects(
    guardianSession(post({ admissionNumber: NUMBER, fullNames: 'Banda  mary ANNE', password: 'right-pass' }), env, w.tools),
    (e) => e.status === 403 && e.message === BLOCKED,
  );
});
