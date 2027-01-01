import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  PNG,
  fails,
  draft,
  attach,
  submit,
  momo,
  paidClaim,
  decide,
  statusOf,
} from './_admissions_helpers.js';

describe('Application fee', () => {
  it('has the Bursar set the numbers to pay to', async () => {
    const w = world();
    const methods = [{ method: 'mtn', number: '0700000004', name: 'Test School' }];
    await assert.rejects(w.call('PUT', '/admissions/payment-details',
      { json: { methods }, staff: 'reg' }), fails(403));
    await w.call('PUT', '/admissions/payment-details', { json: { methods }, staff: 'bur' });
    const shown = await (await w.call('GET', '/admissions/payment-details')).json();
    assert.equal(shown.amount, 50000);
    assert.equal(shown.methods[0].number, '+256700000004');
  });
});
