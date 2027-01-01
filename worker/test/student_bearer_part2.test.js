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
