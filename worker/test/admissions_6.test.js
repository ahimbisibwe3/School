import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import { cleanRejectedApplications } from '../src/admissions_decision.js';
import {
  world,
  clearLetter,
  fails,
  draft,
  paidClaim,
  statusOf,
} from './_admissions_helpers.js';

describe('Registrar decisions', () => {
  const stageTo = (w, app, json, staff = 'reg') =>
    w.call('POST', `/admissions/applications/${app.id}/decision`, { json, staff });
  // Admission needs a passed interview and the letter; the interview itself is
  // covered under "Interview and admission letter".
  const admit = (w, app, admissionNumber = 'ADM-1', staff = 'reg') => {
    const row = w.store.get(`admission_applications/${app.id}`);
    if (row && !row.interview) row.interview = { result: 'passed' };
    clearLetter(w, app);
    return w.call('POST', `/admissions/applications/${app.id}/admitted`,
      { json: { admissionNumber }, staff });
  };
  const withStudent = (w) => w.store.set('students/s1', { admissionNumber: 'ADM-1' });
  it('starts as new, and the Registrar’s office marks it contacted', async () => {
    const w = world();
    const app = await paidClaim(w);
    assert.equal((await statusOf(w, app)).stage, 'new');
    await stageTo(w, app, { stage: 'contacted' });
    assert.equal((await statusOf(w, app)).stage, 'contacted');
    await stageTo(w, app, { stage: 'new' }, 'sec');
    assert.equal((await statusOf(w, app)).stage, 'new');
    const record = w.store.get(`admission_applications/${app.id}`);
    assert.equal(record.stageBy, 'sec');
  });
  it('is for the Registrar’s office only, on a real submitted application', async () => {
    const w = world();
    const app = await paidClaim(w);
    for (const staff of ['bur']) {
      await assert.rejects(stageTo(w, app, { stage: 'contacted' }, staff), fails(403));
    }
    w.store.set('staff/cook', { id: 'cook', status: 'active', role: 'staffMember', roles: [] });
    await assert.rejects(stageTo(w, app, { stage: 'contacted' }, 'cook'), fails(403));
    await assert.rejects(
      w.call('POST', `/admissions/applications/${app.id}/decision`, { json: { stage: 'contacted' } }),
      fails(401));
    await assert.rejects(stageTo(w, { id: 'a'.repeat(32) }, { stage: 'contacted' }), fails(404));
    const unsent = await draft(w);
    await assert.rejects(stageTo(w, unsent, { stage: 'contacted' }), fails(404));
    await assert.rejects(stageTo(w, app, { stage: 'admitted' }), fails(400));
    await assert.rejects(stageTo(w, app, { stage: 'rejected' }), fails(400));
    assert.equal((await statusOf(w, app)).stage, 'new');
  });
  it('a rejection needs a reason, which the applicant sees', async () => {
    const w = world();
    const app = await paidClaim(w);
    for (const reason of [undefined, '', ' ab ', 'x'.repeat(201), 42]) {
      await assert.rejects(stageTo(w, app, { stage: 'rejected', reason }), fails(400));
    }
    await stageTo(w, app, { stage: 'rejected', reason: '  Does not meet the entry grades  ' });
    const now = await statusOf(w, app);
    assert.equal(now.stage, 'rejected');
    assert.equal(now.reason, 'Does not meet the entry grades');
    assert.ok(w.store.get(`admission_applications/${app.id}`).rejectedAt instanceof Date);
  });
  it('a rejection can be reopened, and the reason goes with it', async () => {
    const w = world();
    const app = await paidClaim(w);
    await stageTo(w, app, { stage: 'rejected', reason: 'Incomplete documents' });
    await stageTo(w, app, { stage: 'contacted' });
    const now = await statusOf(w, app);
    assert.equal(now.stage, 'contacted');
    assert.equal(now.reason, '');
    const record = w.store.get(`admission_applications/${app.id}`);
    assert.equal(record.rejectedAt, null);
    assert.equal(record.rejectionReason, '');
  });
  it('an admitted applicant is told so, with the number; the decision is then final', async () => {
    const w = world();
    const app = await paidClaim(w);
    withStudent(w);
    await admit(w, app);
    const now = await statusOf(w, app);
    assert.equal(now.stage, 'admitted');
    assert.equal(now.admittedNumber, 'ADM-1');
    assert.equal(now.reason, '');
    await assert.rejects(stageTo(w, app, { stage: 'rejected', reason: 'Changed our mind' }), fails(409));
    await assert.rejects(stageTo(w, app, { stage: 'new' }), fails(409));
  });
});
