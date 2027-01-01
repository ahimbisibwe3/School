import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { world, fails, draft, attach, submit } from './_admissions_helpers.js';

describe('Admission letter stages', () => {
  const setup = (over = {}) => ({
    tuition: 1500000,
    lines: [{ name: 'Tuition', amount: 1200000 }, { name: 'Functional fees', amount: 300000 }],
    requirements: [{ id: 'r1', name: 'Surgical gloves', quantity: '2 boxes' }],
    autoConfirm: false,
    ...over,
  });
  const details = {
    track: 'nursing', semester: 'Semester 1, July 2027', className: 'Year 1 Direct Nursing',
    startDate: '2027-08-02', subjects: ['Anatomy'], schoolInfo: 'Reporting time is 8am.',
  };
  const ready = async (w, classSetup = setup()) => {
    const app = await draft(w);
    await attach(w, app);
    await submit(w, app);
    w.store.set('students/s1', { admissionNumber: 'ADM-1' });
    w.store.set('class_tuition/nursing_Y1S1', classSetup);
    const base = `/admissions/applications/${app.id}`;
    await w.call('POST', `${base}/interview`, { json: { result: 'passed', score: 70 }, staff: 'reg' });
    return { app, base };
  };
  const post = (w, path, json, staff = 'reg') => w.call('POST', path, { json, staff });
  const admit = (w, base) => post(w, `${base}/admitted`, { admissionNumber: 'ADM-1' });
  it('lists the letters waiting for the Bursar, with the class values', async () => {
    const w = world();
    const { base } = await ready(w);
    const list = (staff) => w.call('GET', '/admissions/letters', { staff });
    await post(w, `${base}/letter`, details);
    assert.deepEqual((await (await list('bur')).json()).letters, []); // still a draft
    await post(w, `${base}/letter/review`, {});
    await assert.rejects(list('reg'), fails(403));
    const { letters } = await (await list('bur')).json();
    assert.equal(letters.length, 1);
    assert.equal(letters[0].letter.className, 'Year 1 Direct Nursing');
    assert.equal(letters[0].setup.tuition, 1500000);
    assert.equal(letters[0].setup.requirements[0].name, 'Surgical gloves');
    await post(w, `${base}/letter/confirm`, {}, 'bur');
    assert.deepEqual((await (await list('bur')).json()).letters, []);
  });
});
