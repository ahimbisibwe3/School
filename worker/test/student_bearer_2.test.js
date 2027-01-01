import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  token,
  pinned,
  guardianHeaders,
  num,
  key,
  student,
  docs,
  fees,
  userTokenReads,
  link,
  status,
  post,
} from './_student_bearer_helpers.js';

describe('student Bearer: UHPAB files', () => {
  const file = (path, headers, method = 'GET') =>
    status(`/files/uhpab/${path}`, { method, headers });

  it('lets a student download their own published document', async () => {
    assert.equal(await file(`${key('001')}/d1/slip.pdf`, pinned('s1')), 200);
    assert.deepEqual(userTokenReads, []);
  });
  it('refuses another student\u2019s folder, unpublished files and wrong names', async () => {
    assert.equal(await file(`${key('001')}/d1/slip.pdf`, pinned('s2')), 403);
    assert.equal(await file(`${key('001')}/d2/draft.pdf`, pinned('s1')), 404);
    assert.equal(await file(`${key('001')}/d1/other.pdf`, pinned('s1')), 404);
  });
  it('refuses writes, or a student who is not active', async () => {
    assert.equal(await file(`${key('001')}/d1/slip.pdf`, pinned('s1'), 'DELETE'), 403);
    assert.equal(await file(`${key('001')}/d1/slip.pdf`, pinned('s3')), 403);
  });
  it('holds the file while fees are unpaid', async () => {
    fees[0].paid = 100;
    assert.equal(await file(`${key('001')}/d1/slip.pdf`, pinned('s1')), 403);
  });
  it('still lets the registrar download', async () => {
    assert.equal(await file(`${key('001')}/d1/slip.pdf`,
      { Authorization: `Bearer ${token('reg')}` }), 200);
  });
});

describe('student Bearer: fees', () => {
  const ask = (headers, body) => post('/fees', headers, body);

  it('returns the signed-in student\u2019s own fees', async () => {
    const res = await ask(pinned('s1'), { code: 'PN1001' });
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.records[0].admissionNumber, num('001'));
    assert.deepEqual(userTokenReads, []);
  });
  it('needs no payment code: the account is the proof', async () => {
    const res = await ask(pinned('s1'), {});
    assert.equal(res.status, 200);
    assert.equal((await res.json()).records[0].paymentNumber, 'PN1001');
  });
  it('shows who recorded and prepared each payment, and the brought-forward amount', async () => {
    const body = await (await ask(pinned('s1'), {})).json();
    const [record] = body.records;
    assert.deepEqual(record.payments[0].recordedBy, { name: 'Grace Namuli', position: 'bursar' });
    assert.equal(record.payments[0].preparedBy.name, 'Peter Okello');
    assert.equal(record.broughtForward, 0);
  });
  it('ignores a typed payment code and a typed admission number', async () => {
    const res = await ask(pinned('s1'), { code: 'PN1002', admissionNumber: num('002') });
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.records[0].admissionNumber, num('001'));
  });
  it('serves a student who has graduated and still owes fees', async () => {
    assert.equal((await ask(pinned('s6'), {})).status, 200);
  });
  it('refuses no sign-in, no link or a forged token', async () => {
    assert.equal((await ask({}, {})).status, 401);
    assert.equal((await ask(pinned('stranger'), {})).status, 403);
    assert.equal((await ask({ Authorization: 'Bearer junk' }, {})).status, 401);
  });
  it('allows five lookups a day per student', async () => {
    for (let i = 0; i < 5; i += 1) assert.equal((await ask(pinned('s1'), {})).status, 200);
    assert.equal((await ask(pinned('s1'), {})).status, 429);
  });
  it('gives each student their own five', async () => {
    for (let i = 0; i < 6; i += 1) await ask(pinned('s1'), {});
    assert.equal((await ask(pinned('s1'), {})).status, 429);
    assert.equal((await ask(pinned('s2'), {})).status, 200);
  });
  it('lets a guardian session read the same fees, sharing the same five', async () => {
    const g = guardianHeaders('s1');
    for (let i = 0; i < 3; i += 1) assert.equal((await ask(g, {})).status, 200);
    for (let i = 0; i < 2; i += 1) assert.equal((await ask(pinned('s1'), {})).status, 200);
    assert.equal((await ask(g, {})).status, 429);
  });
  it('refuses a guardian whose student account was reset or blocked', async () => {
    delete docs[`student_link_owners/${key('001')}`];
    assert.equal((await ask(guardianHeaders('s1'), {})).status, 403);
  });
});
