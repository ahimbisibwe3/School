import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  ADMISSION_NUMBER,
  KEY,
  unit,
  docs,
  fees,
  setFees,
  results,
  file,
} from './_uhpab_helpers.js';

describe('UHPAB results', () => {
  it('sends only published results to a student whose fees are cleared', async () => {
    const res = await results();
    assert.equal(res.status, 200);
    assert.equal(res.body.blocked, false);
    assert.deepEqual(res.body.units.map((u) => [u.subjectId, u.mark]), [['s1', 45]]);
    assert.deepEqual(res.body.documents.map((d) => d.id), ['d1']);
  });

  it('ignores a published flag inside a unit: only publishedUnits counts', async () => {
    docs[`uhpab_results/${KEY}`].units = {
      s1: unit(45, false), s2: unit(80, true), s3: unit(90, true),
    };
    docs[`uhpab_results/${KEY}`].publishedUnits = ['s1', 'gone'];
    const res = await results();
    assert.deepEqual(res.body.units.map((u) => u.subjectId), ['s1']);
    delete docs[`uhpab_results/${KEY}`].publishedUnits;
    assert.deepEqual((await results()).body.units, []);
  });

  it('blocks for any balance, an unpriced record or no record, and sends nothing', async () => {
    for (const records of [
      [{ tuition: 1000000, paid: 999000 }],
      [{ tuition: 1000, paid: 1000 }, { tuition: 1000, paid: 0 }],
      [{ tuition: 0, paid: 0 }],
      [],
    ]) {
      setFees(records);
      const res = await results();
      assert.deepEqual(res.body, { blocked: true, units: [], documents: [] });
    }
  });

  it('opens a blocked student only when the Bursar allows it', async () => {
    setFees([]);
    docs[`result_clearance/${KEY}`] = { allowed: false };
    assert.equal((await results()).body.blocked, true);
    docs[`result_clearance/${KEY}`] = { allowed: true };
    assert.equal((await results()).body.blocked, false);
  });

  it('refuses accounts with no link, terminated students and no sign-in', async () => {
    assert.equal((await results('nobody')).status, 403);
    assert.equal((await results('gone')).status, 403);
    assert.equal((await results(null)).status, 401);
  });

  it('refuses a bare admission number with no sign-in', async () => {
    assert.equal((await results(null, ADMISSION_NUMBER)).status, 401);
  });

  it('ignores a typed number when signed in', async () => {
    const res = await results('stu', 'SOMEONE/ELSE/1');
    assert.equal(res.status, 200);
    assert.deepEqual(res.body.documents.map((d) => d.id), ['d1']);
  });

  it('lets only the registrar upload and delete', async () => {
    const path = `${KEY}/d1/slip.pdf`;
    assert.equal(await file('PUT', path, { uid: 'boss', body: 'x' }), 403);
    assert.equal(await file('PUT', path, { uid: 'money', body: 'x' }), 403);
    assert.equal(await file('PUT', path, { uid: 'stu', body: 'x' }), 403);
    assert.equal(await file('PUT', path, { admissionNumber: ADMISSION_NUMBER, body: 'x' }), 401);
    assert.equal(await file('PUT', path, { body: 'x' }), 401);
    assert.equal(await file('PUT', path, { uid: 'reg', body: 'x' }), 201);
    assert.equal(await file('GET', path, { uid: 'boss' }), 200);
    assert.equal(await file('GET', path, { uid: 'money' }), 403);
    // A Registrar assistant reads, but does not write; others stay out.
    assert.equal(await file('GET', path, { uid: 'regasst' }), 200);
    assert.equal(await file('PUT', path, { uid: 'regasst', body: 'x' }), 403);
    assert.equal(await file('DELETE', path, { uid: 'regasst' }), 403);
    assert.equal(await file('GET', path, { uid: 'bursarasst' }), 403);
    assert.equal(await file('GET', path, { uid: 'askari' }), 403);
    assert.equal(await file('DELETE', path, { uid: 'boss' }), 403);
    assert.equal(await file('DELETE', path, { uid: 'reg' }), 204);
  });

  it('applies publishing and the fee block to downloads', async () => {
    await file('PUT', `${KEY}/d1/slip.pdf`, { uid: 'reg', body: 'x' });
    await file('PUT', `${KEY}/d2/draft.pdf`, { uid: 'reg', body: 'x' });
    assert.equal(await file('GET', `${KEY}/d1/slip.pdf`, { uid: 'stu' }), 200);
    assert.equal(await file('GET', `${KEY}/d2/draft.pdf`, { uid: 'stu' }), 404);
    assert.equal(await file('GET', `${KEY}/d1/slip.pdf`, { uid: 'gone' }), 403);
    assert.equal(await file('GET', `${KEY}/d1/slip.pdf`, { admissionNumber: ADMISSION_NUMBER }), 401);
    setFees([{ tuition: 1000, paid: 0 }]);
    assert.equal(await file('GET', `${KEY}/d1/slip.pdf`, { uid: 'stu' }), 403);
  });
});
