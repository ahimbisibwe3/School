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
  it('pushes a hidden-text notice to the applicant\'s phone, once per change', async () => {
    const w = world();
    const { app, base, reference } = await ready(w);
    assert.equal((await register(w, reference)).status, 200);
    await register(w, reference); // the same phone twice is one device
    await w.call('POST', `${base}/interview`, { json: { result: 'passed', score: 72 }, staff: 'reg' });
    await w.call('POST', `${base}/interview`, { json: { result: 'passed', score: 72 }, staff: 'reg' });
    assert.equal(w.pushes.length, 1);
    assert.equal(w.pushes[0].notice.sensitive, true);
    assert.doesNotMatch(JSON.stringify(w.pushes[0].notice), /passed|admitted/i);
    clearLetter(w, app);
    await w.call('POST', `${base}/admitted`,
      { json: { admissionNumber: 'ADM-1' }, staff: 'reg' });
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
