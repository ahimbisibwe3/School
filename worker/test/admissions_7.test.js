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
  it('drafts the letter from the class and needs a passed interview and a set-up class', async () => {
    const w = world();
    const { app, base } = await ready(w);
    await assert.rejects(post(w, `${base}/letter`, { ...details, track: 'unknown' }), fails(409));
    await assert.rejects(post(w, `${base}/letter`, details, 'bur'), fails(403));
    assert.equal((await post(w, `${base}/letter`, details)).status, 200);
    assert.equal(w.store.get(`admission_applications/${app.id}`).letter.status, 'draft');
    const w2 = world();
    const early = await draft(w2);
    await attach(w2, early);
    await submit(w2, early);
    w2.store.set('class_tuition/nursing_Y1S1', setup());
    await assert.rejects(post(w2, `/admissions/applications/${early.id}/letter`, details), fails(409));
  });
  it('tells the Bursars when a letter needs review, not when the class auto-confirms', async () => {
    const letterNotices = (w) => [...w.store.keys()].filter((k) => k.startsWith('notices/admletter_'));
    const w = world();
    const { base } = await ready(w);
    await post(w, `${base}/letter`, details);
    assert.equal(letterNotices(w).length, 0); // a draft tells nobody
    await post(w, `${base}/letter/review`, {});
    const [key] = letterNotices(w);
    assert.equal(letterNotices(w).length, 1);
    assert.equal(w.store.get(key).toUid, 'bur');
    assert.equal(w.store.get(key).kind, 'admission_application');
    const auto = world();
    const next = await ready(auto, setup({ autoConfirm: true }));
    await post(auto, `${next.base}/letter`, details);
    await post(auto, `${next.base}/letter/review`, {});
    assert.equal(letterNotices(auto).length, 0);
  });
  it('tells the Bursars a new student needs a fee record, with the tuition in the letter', async () => {
    const feeNotices = (w) => [...w.store].filter(([k]) => k.startsWith('notices/admfee_'));
    for (const autoConfirm of [false, true]) {
      const w = world();
      const { base } = await ready(w, setup({ autoConfirm }));
      await post(w, `${base}/letter`, details);
      await post(w, `${base}/letter/review`, {});
      if (!autoConfirm) await post(w, `${base}/letter/confirm`, {}, 'bur');
      assert.equal(feeNotices(w).length, 0); // not before it is sent
      await admit(w, base);
      await admit(w, base); // a retry tells nobody twice
      const [[, notice]] = feeNotices(w);
      assert.equal(feeNotices(w).length, 1);
      assert.equal(notice.toUid, 'bur');
      assert.equal(notice.ref.type, 'new_student_fee');
      assert.match(notice.body, /ADM-1/);
      assert.match(notice.body, /1,500,000/);
    }
  });
  it('cannot admit without a cleared letter, whatever details are typed in', async () => {
    const w = world();
    const { app, base } = await ready(w);
    const typed = { admissionNumber: 'ADM-1', offer: { ...details, requirements: 'Bring nothing.' } };
    await assert.rejects(post(w, `${base}/admitted`, typed), fails(409)); // no letter at all
    await post(w, `${base}/letter`, details);
    await assert.rejects(post(w, `${base}/admitted`, typed), fails(409)); // a draft is not enough
    assert.equal(w.store.get(`admission_applications/${app.id}`).admittedNumber, undefined);
    await post(w, `${base}/letter/review`, {});
    await post(w, `${base}/letter/confirm`, {}, 'bur');
    await post(w, `${base}/admitted`, typed);
    // The class values are sent, not what was typed.
    assert.equal(w.store.get(`admission_applications/${app.id}`).offer.requirements, 'Surgical gloves, 2 boxes');
  });
});
