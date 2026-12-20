import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { studentKey, studentStatus, unlink } from '../src/student_account.js';
import { relink } from '../src/student_recovery.js';
import {
  env,
  NUMBER,
  NEXT,
  KEY,
  world,
  post,
  fails,
  record,
  link,
  reenter,
} from './_account_lock_helpers.js';

describe('re-entry and corrections', () => {
  it('moves the link to the new record by itself', async () => {
    const w = world();
    link(w);
    reenter(w);
    w.store.set(`student_profiles/${KEY}`, { photo: new Uint8Array([1, 2]) });
    w.store.set('student_questions/q1', { studentKey: KEY, createdAt: '2026-12-01T00:00:00Z' });
    await studentStatus(new Request('https://worker.example/x', {
      headers: { Authorization: 'Bearer token' },
    }), env, w.tools);
    assert.equal(w.store.get('student_links/uid-1').studentId, 's2');
    assert.equal(w.store.get(`student_link_owners/${studentKey(NEXT)}`).uid, 'uid-1');
    assert.equal(w.store.get(`student_link_owners/${KEY}`).uid, 'uid-1');
    assert.ok(w.store.get(`student_profiles/${studentKey(NEXT)}`).photo);
    assert.equal(w.store.has(`student_profiles/${KEY}`), false);
    assert.equal(w.store.get('student_questions/q1').studentKey, studentKey(NEXT));
    assert.ok(w.store.get('student_questions/q1').createdAt instanceof Date);
  });

  it('moves every question of a student with more than one batch', async () => {
    const w = world();
    link(w);
    reenter(w);
    for (let i = 0; i < 95; i++) {
      w.store.set(`student_questions/q${i}`, { studentKey: KEY, createdAt: '2026-12-01T00:00:00Z' });
    }
    const check = () => studentStatus(new Request('https://worker.example/x', {
      headers: { Authorization: 'Bearer token' },
    }), env, w.tools);
    const under = (key) => [...w.store.entries()]
      .filter(([path, doc]) => path.startsWith('student_questions/') && doc.studentKey === key).length;
    const NEW = studentKey(NEXT);

    await check();
    assert.equal(under(NEW), 40);
    assert.deepEqual(w.store.get('student_links/uid-1').questionsFrom, [KEY]);
    await check();
    assert.equal(under(NEW), 80);
    await check();
    assert.equal(under(NEW), 95);
    assert.equal(under(KEY), 0);
    assert.equal('questionsFrom' in w.store.get('student_links/uid-1'), false);
    // The link keeps its other details, and a further check changes nothing.
    assert.equal(w.store.get('student_links/uid-1').studentKey, NEW);
    await check();
    assert.equal(under(NEW), 95);
  });

  it('keeps moving old questions when the student is moved again', async () => {
    const w = world();
    link(w);
    reenter(w);
    for (let i = 0; i < 50; i++) {
      w.store.set(`student_questions/q${i}`, { studentKey: KEY, createdAt: '2026-12-01T00:00:00Z' });
    }
    w.state.who = 'reg';
    w.store.set('students/s3', { name: 'Mary Anne Banda', studentNumber: 'ADM-JUL27-DNE-001' });
    // First move (relink): 40 of 50 move, 10 wait under the first key.
    await relink(post({ studentNumber: NUMBER, newStudentNumber: NEXT }), env, w.tools);
    assert.deepEqual(w.store.get('student_links/uid-1').questionsFrom, [KEY]);
    // Second move before the first finished: nothing is stranded.
    await relink(post({ studentNumber: NEXT, newStudentNumber: 'ADM-JUL27-DNE-001' }), env, w.tools);
    const last = studentKey('ADM-JUL27-DNE-001');
    const count = (key) => [...w.store.entries()]
      .filter(([path, doc]) => path.startsWith('student_questions/') && doc.studentKey === key).length;
    assert.equal(count(KEY) + count(studentKey(NEXT)) + count(last), 50);
    assert.equal(count(KEY), 0);
  });

  it('frees both numbers on unlink after a re-entry', async () => {
    const w = world();
    link(w);
    reenter(w);
    w.store.set('student_links/uid-1', { studentId: 's2', studentNumber: NEXT, studentKey: studentKey(NEXT) });
    w.store.set(`student_link_owners/${studentKey(NEXT)}`, { uid: 'uid-1' });
    w.state.who = 'reg';
    await unlink(post({ studentNumber: NUMBER }), env, w.tools);
    assert.equal(w.store.has(`student_link_owners/${studentKey(NEXT)}`), false);
  });

  it('lets the Registrar move a link, and nobody else', async () => {
    const w = world();
    link(w);
    w.store.set('students/s2', { name: 'Mary Anne Banda', studentNumber: NEXT });
    const body = { studentNumber: NUMBER, newStudentNumber: NEXT };
    w.state.who = 'burs';
    await fails(relink(post(body), env, w.tools), 403);
    w.state.who = 'reg';
    await relink(post(body), env, w.tools);
    assert.equal(w.store.get('student_links/uid-1').studentNumber, NEXT);
    assert.equal(w.store.has(`student_link_owners/${KEY}`), false);
  });
});
