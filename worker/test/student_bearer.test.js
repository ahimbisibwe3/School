import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  service,
  NOW,
  token,
  pinned,
  num,
  student,
  docs,
  students,
  fees,
  userTokenReads,
  link,
  send,
  status,
  FILE,
  post,
} from './_student_bearer_helpers.js';

describe('student Bearer: subject files', () => {
  it('lets a linked student with a PIN session download', async () => {
    assert.equal(await status(FILE, { headers: pinned('s1') }), 200);
  });
  it('reads a linked student with the service account only', async () => {
    await status(FILE, { headers: pinned('s1') });
    assert.deepEqual(userTokenReads, []);
  });
  it('allows retake and pushed-back students', async () => {
    for (const uid of ['s4', 's5']) {
      assert.equal(await status(FILE, { headers: pinned(uid) }), 200, uid);
    }
  });
  it('needs no PIN: a signed-in linked student reads with any claim value', async () => {
    const plain = { Authorization: `Bearer ${token('s1')}` };
    assert.equal(await status(FILE, { headers: plain }), 200);
    assert.equal(await status(FILE, { headers: pinned('s1', { pinUntil: 0 }) }), 200);
    assert.equal(await status(FILE, { headers: pinned('s1', { pinUntil: 'soon' }) }), 200);
    assert.deepEqual(userTokenReads, []);
  });
  it('still refuses no token and an account with no link', async () => {
    assert.equal(await status(FILE, {}), 401);
    assert.equal(await status(FILE, { headers: pinned('nobody') }), 403);
  });
  it('refuses an unverified email', async () => {
    assert.equal(await status(FILE, { headers: pinned('s1', { email_verified: false }) }), 403);
  });
  it('refuses suspended and graduated students, and other programmes', async () => {
    for (const uid of ['s3', 's6', 's2']) {
      assert.equal(await status(FILE, { headers: pinned(uid) }), 403, uid);
    }
  });
  it('refuses a link whose student record is gone', async () => {
    assert.equal(await status(FILE, { headers: pinned('ghost') }), 403);
  });
  it('refuses writes', async () => {
    assert.equal(await status(FILE, { method: 'DELETE', headers: pinned('s1') }), 403);
    assert.equal(await status('/files/subjects/anatomy/content/b.pdf',
      { method: 'PUT', headers: pinned('s1'), body: 'x' }), 403);
  });
  it('ignores a typed admission number when signed in', async () => {
    // s2 is midwifery; the header names a nursing student. The link decides.
    assert.equal(await status(FILE,
      { headers: { ...pinned('s2'), 'X-Admission-Number': num('001') } }), 403);
  });
  it('gives no access to an account with no link and no staff or tutor record', async () => {
    assert.equal(await status(FILE, { headers: pinned('stranger') }), 403);
  });
  it('rejects a forged token', async () => {
    assert.equal(await status(FILE, { headers: { Authorization: 'Bearer junk' } }), 401);
  });
  it('still lets the registrar through, reading staff records as the caller', async () => {
    assert.equal(await status(FILE, { headers: { Authorization: `Bearer ${token('reg')}` } }), 200);
    // Proves the guard above can see a read made with the caller's own token.
    assert.deepEqual(userTokenReads, ['/staff/reg']);
  });
  it('stops at once when the Registrar unlinks the student', async () => {
    delete docs['student_links/s1'];
    assert.equal(await status(FILE, { headers: pinned('s1') }), 403);
  });
});

describe('student Bearer: UHPAB results', () => {
  const results = (headers, body = {}) => post('/uhpab', headers, body);

  it('returns the signed-in student\u2019s own published results', async () => {
    const res = await results(pinned('s1'));
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.blocked, false);
    assert.deepEqual(body.units.map((u) => [u.subjectId, u.mark]), [['u1', 61]]);
    assert.deepEqual(body.documents.map((d) => d.id), ['d1']);
    assert.deepEqual(userTokenReads, []);
  });
  it('ignores a typed number: another student\u2019s results never come back', async () => {
    const res = await results(pinned('s1'), { admissionNumber: num('002') });
    assert.deepEqual((await res.json()).units.map((u) => u.mark), [61]);
  });
  it('refuses no link or a student who is not active', async () => {
    assert.equal((await results(pinned('stranger'))).status, 403);
    for (const uid of ['s3', 's4', 's5', 's6']) {
      assert.equal((await results(pinned(uid))).status, 403, uid);
    }
  });
  it('holds results while fees are unpaid', async () => {
    fees[0].paid = 100;
    const body = await (await results(pinned('s1'))).json();
    assert.equal(body.blocked, true);
    assert.deepEqual(body.units, []);
  });
  it('rejects a forged token', async () => {
    assert.equal((await results({ Authorization: 'Bearer junk' })).status, 401);
  });
});
