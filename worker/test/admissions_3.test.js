import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  letter,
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
      { json: { result: 'passed' }, staff: 'bur' }), fails(403));
    await assert.rejects(w.call('POST', `${base}/interview`,
      { json: { result: 'maybe' }, staff: 'reg' }), fails(400));
    await assert.rejects(w.call('POST', `${base}/interview`,
      { json: { result: 'not_admitted' }, staff: 'reg' }), fails(400)); // needs a reason
    assert.equal((await w.call('POST', `${base}/interview`,
      { json: { result: 'passed', date: '2027-07-20' }, staff: 'sec' })).status, 200);
  });

  it('refuses to admit before a passed interview, then keeps the letter', async () => {
    const w = world();
    const { app, base, reference } = await ready(w);
    const admit = (json = { admissionNumber: 'ADM-1', offer: letter }) =>
      w.call('POST', `${base}/admitted`, { json, staff: 'reg' });
    await assert.rejects(admit(), fails(409));
    await w.call('POST', `${base}/interview`,
      { json: { result: 'not_admitted', note: 'Did not attend' }, staff: 'reg' });
    await assert.rejects(admit(), fails(409));
    assert.equal((await status(w, reference)).admission, null);
    await w.call('POST', `${base}/interview`, { json: { result: 'passed' }, staff: 'reg' });
    await assert.rejects(admit({ admissionNumber: 'ADM-1' }), fails(400)); // no letter
    await assert.rejects(admit({ admissionNumber: 'ADM-1', offer: { ...letter, subjects: [] } }),
      fails(400));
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

  it('pushes a hidden-text notice to the applicant\'s phone, once per change', async () => {
    const w = world();
    const { base, reference } = await ready(w);
    assert.equal((await register(w, reference)).status, 200);
    await register(w, reference); // the same phone twice is one device
    await w.call('POST', `${base}/interview`, { json: { result: 'passed' }, staff: 'reg' });
    await w.call('POST', `${base}/interview`, { json: { result: 'passed' }, staff: 'reg' });
    assert.equal(w.pushes.length, 1);
    assert.equal(w.pushes[0].notice.sensitive, true);
    assert.doesNotMatch(JSON.stringify(w.pushes[0].notice), /passed|admitted/i);
    await w.call('POST', `${base}/admitted`,
      { json: { admissionNumber: 'ADM-1', offer: letter }, staff: 'reg' });
    assert.equal(w.pushes.length, 2);
  });

  it('only registers a phone for the right reference and number', async () => {
    const w = world();
    const { reference } = await ready(w);
    await assert.rejects(w.call('POST', '/admissions/device',
      { json: { reference, phone: '0700000009', token: 'x'.repeat(40) } }), fails(404));
    await assert.rejects(register(w, reference, 'short'), fails(400));
  });

  it('keeps one wording template the Registrar\'s office can change', async () => {
    const w = world();
    const put = (staff) => w.call('PUT', '/admissions/offer-template', {
      json: { requirements: 'Bring a torch.', schoolInfo: 'Fees are due in week 1.' }, staff });
    await assert.rejects(put('bur'), fails(403));
    await put('sec');
    const got = await (await w.call('GET', '/admissions/offer-template', { staff: 'reg' })).json();
    assert.equal(got.requirements, 'Bring a torch.');
    await assert.rejects(w.call('GET', '/admissions/offer-template', { staff: 'bur' }), fails(403));
  });
});
