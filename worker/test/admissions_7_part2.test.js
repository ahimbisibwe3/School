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
  it('holds the letter until the Bursar confirms it', async () => {
    const w = world();
    const { app, base } = await ready(w);
    await post(w, `${base}/letter`, details);
    await assert.rejects(admit(w, base), fails(409)); // not submitted yet
    await post(w, `${base}/letter/review`, {});
    await assert.rejects(admit(w, base), fails(409)); // waiting for the Bursar
    await assert.rejects(post(w, `${base}/letter/confirm`, {}, 'reg'), fails(403));
    assert.equal((await post(w, `${base}/letter/confirm`, {}, 'bur')).status, 200);
    assert.equal((await admit(w, base)).status, 200);
    const saved = w.store.get(`admission_applications/${app.id}`);
    assert.equal(saved.letter.status, 'sent');
    assert.equal(saved.offer.tuition.total, 1500000);
    assert.equal(saved.offer.requirements, 'Surgical gloves, 2 boxes');
  });
  it('asks the Bursar again if the class changed after confirming', async () => {
    const w = world();
    const { base } = await ready(w);
    await post(w, `${base}/letter`, details);
    await post(w, `${base}/letter/review`, {});
    await post(w, `${base}/letter/confirm`, {}, 'bur');
    w.store.set('class_tuition/nursing_Y1S1', setup({ tuition: 1600000, lines: [{ name: 'Tuition', amount: 1600000 }] }));
    await assert.rejects(admit(w, base), fails(409));
    await post(w, `${base}/letter/review`, {});
    await post(w, `${base}/letter/confirm`, {}, 'bur');
    assert.equal((await admit(w, base)).status, 200);
  });
  it('lets the Registrar send without the Bursar when the class has auto-confirm', async () => {
    const w = world();
    const { app, base } = await ready(w, setup({ autoConfirm: true }));
    await post(w, `${base}/letter`, details);
    await assert.rejects(admit(w, base), fails(409)); // still must be submitted
    await post(w, `${base}/letter/review`, {});
    assert.equal((await admit(w, base)).status, 200);
    assert.equal(w.store.get(`admission_applications/${app.id}`).offer.tuition.total, 1500000);
  });
  it('keeps the amounts of a letter already sent', async () => {
    const w = world();
    const { app, base } = await ready(w, setup({ autoConfirm: true }));
    await post(w, `${base}/letter`, details);
    await post(w, `${base}/letter/review`, {});
    await admit(w, base);
    w.store.set('class_tuition/nursing_Y1S1', setup({ tuition: 2000000, lines: [{ name: 'Tuition', amount: 2000000 }] }));
    assert.equal(w.store.get(`admission_applications/${app.id}`).offer.tuition.total, 1500000);
    await assert.rejects(post(w, `${base}/letter`, details), fails(409)); // already admitted
  });
  it('says whether the letter can be sent before anything is created', async () => {
    const w = world();
    const { app, base } = await ready(w);
    await assert.rejects(post(w, `${base}/letter/ready`, {}), fails(409)); // no letter yet
    await post(w, `${base}/letter`, details);
    await assert.rejects(post(w, `${base}/letter/ready`, {}), fails(409)); // not submitted
    await post(w, `${base}/letter/review`, {});
    await assert.rejects(post(w, `${base}/letter/ready`, {}), fails(409)); // Bursar not confirmed
    await post(w, `${base}/letter/confirm`, {}, 'bur');
    assert.equal((await post(w, `${base}/letter/ready`, {})).status, 200);
    assert.equal(w.store.get(`admission_applications/${app.id}`).letter.status, 'confirmed');
  });
});
