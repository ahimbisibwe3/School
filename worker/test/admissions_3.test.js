import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  clearLetter,
  fails,
  draft,
  attach,
  submit,
} from './_admissions_helpers.js';

describe('Interview and admission letter', () => {
  const ready = async (w) => {
    const app = await draft(w);
    await attach(w, app);
    const { reference } = await (await submit(w, app)).json();
    w.store.set('students/s1', { admissionNumber: 'ADM-1' });
    return { app, reference, base: `/admissions/applications/${app.id}` };
  };
  const status = async (w, reference) => (await w.call('POST', '/admissions/status',
    { json: { reference, phone: '0700000001' } })).json();
  const register = (w, reference, token = 'x'.repeat(40)) => w.call('POST', '/admissions/device',
    { json: { reference, phone: '0700000001', token } });
  it('lets only the Registrar\'s office record the interview', async () => {
    const w = world();
    const { base } = await ready(w);
    await assert.rejects(w.call('POST', `${base}/interview`,
      { json: { result: 'passed', score: 72 }, staff: 'bur' }), fails(403));
    await assert.rejects(w.call('POST', `${base}/interview`,
      { json: { result: 'maybe' }, staff: 'reg' }), fails(400));
    await assert.rejects(w.call('POST', `${base}/interview`,
      { json: { result: 'not_admitted' }, staff: 'reg' }), fails(400)); // needs a reason
    assert.equal((await w.call('POST', `${base}/interview`,
      { json: { result: 'passed', score: 72, date: '2027-07-20' }, staff: 'sec' })).status, 200);
  });
  it('needs a score from 0 to 100 for a pass, and keeps it', async () => {
    const w = world();
    const { base, app } = await ready(w);
    const send = (score) => w.call('POST', `${base}/interview`,
      { json: { result: 'passed', ...(score === undefined ? {} : { score }) }, staff: 'reg' });
    await assert.rejects(send(), fails(400));
    await assert.rejects(send(''), fails(400));
    await assert.rejects(send(-1), fails(400));
    await assert.rejects(send(100.5), fails(400));
    await assert.rejects(send('abc'), fails(400));
    await assert.rejects(send(72.25), fails(400));
    assert.equal((await send(72.5)).status, 200);
    assert.equal(w.store.get(`admission_applications/${app.id}`).interview.score, 72.5);
    // A not-admitted result may carry a score too.
    const w2 = world();
    const next = await ready(w2);
    assert.equal((await w2.call('POST', `${next.base}/interview`,
      { json: { result: 'not_admitted', note: 'Too low', score: 20 }, staff: 'reg' })).status, 200);
    assert.equal(w2.store.get(`admission_applications/${next.app.id}`).interview.score, 20);
  });
  it('refuses to admit before a passed interview, then keeps the letter', async () => {
    const w = world();
    const { app, base, reference } = await ready(w);
    const admit = (json = { admissionNumber: 'ADM-1' }) =>
      w.call('POST', `${base}/admitted`, { json, staff: 'reg' });
    await assert.rejects(admit(), fails(409));
    await w.call('POST', `${base}/interview`,
      { json: { result: 'not_admitted', note: 'Did not attend' }, staff: 'reg' });
    await assert.rejects(admit(), fails(409));
    assert.equal((await status(w, reference)).admission, null);
    await w.call('POST', `${base}/interview`, { json: { result: 'passed', score: 72 }, staff: 'reg' });
    await assert.rejects(admit(), fails(409)); // no letter
    clearLetter(w, app);
    await admit();
    await admit({ admissionNumber: 'ADM-1' }); // a retry keeps the saved letter
    const seen = await status(w, reference);
    assert.equal(seen.interview.result, 'passed');
    assert.equal(seen.admission.admissionNumber, 'ADM-1');
    assert.equal(seen.admission.className, 'Year 1 Direct Nursing');
    assert.deepEqual(seen.admission.subjects, ['Anatomy', 'Nursing fundamentals']);
    assert.equal(w.store.get(`admission_applications/${app.id}`).offer.startDate, '2027-08-02');
  });
  it('shows the applicant nothing about a letter before admission', async () => {
    const w = world();
    const { reference } = await ready(w);
    const seen = await status(w, reference);
    assert.equal(seen.interview, null);
    assert.equal(seen.admission, null);
  });
});
