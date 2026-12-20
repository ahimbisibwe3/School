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
  it('waits for the Bursar, and gives a receipt only once confirmed', async () => {
    const w = world();
    const app = await paidClaim(w);
    let now = await statusOf(w, app);
    assert.equal(now.paymentStatus, 'awaiting');
    assert.equal(now.receipt, null);
    const confirm = { decision: 'confirm', transactionId: 'TX1234567' };
    for (const staff of ['reg', 'sec']) {
      await assert.rejects(decide(w, app, confirm, staff), fails(403));
    }
    await decide(w, app, confirm);
    now = await statusOf(w, app);
    assert.equal(now.paymentStatus, 'confirmed');
    assert.equal(now.receipt.amount, 50000);
    assert.equal(now.receipt.transactionId, 'TX1234567');
    await assert.rejects(decide(w, app, confirm), fails(409));
  });

  it('refuses a transaction ID another application used', async () => {
    const w = world();
    await paidClaim(w);
    const other = await draft(w);
    await attach(w, other);
    await assert.rejects(submit(w, other, momo()), fails(409));
    assert.equal(w.store.get(`admission_applications/${other.id}`).status, 'draft');
  });

  it('lets a rejected applicant send it again, and frees the old ID', async () => {
    const w = world();
    const app = await paidClaim(w);
    await assert.rejects(
      decide(w, app, { decision: 'reject', transactionId: 'TX1234567' }), fails(400));
    await decide(w, app,
      { decision: 'reject', transactionId: 'TX1234567', reason: 'Not received' });
    assert.equal((await statusOf(w, app)).paymentReason, 'Not received');
    assert.equal(w.store.has('admission_transactions/mtn_TX1234567'), false);
    await w.call('PUT', '/admissions/payment-proof?name=again.png', {
      bytes: PNG,
      headers: { 'X-Application-Reference': app.reference, 'X-Application-Phone': '0700000001' },
    });
    await w.call('POST', '/admissions/payment', {
      json: { reference: app.reference, phone: '0700000001',
        ...momo({ transactionId: 'TX7654321' }) },
    });
    assert.equal((await statusOf(w, app)).paymentStatus, 'awaiting');
    // The Bursar was looking at the old ID.
    await assert.rejects(
      decide(w, app, { decision: 'confirm', transactionId: 'TX1234567' }), fails(409));
  });

  it('lets the Bursar record cash paid at the school', async () => {
    const w = world();
    const app = await paidClaim(w, { method: 'school' });
    assert.equal((await statusOf(w, app)).paymentStatus, 'unpaid');
    await decide(w, app, { decision: 'confirm', transactionId: '' });
    assert.equal((await statusOf(w, app)).receipt.method, 'school');
  });

  it('records cash after a rejected transaction', async () => {
    const w = world();
    const app = await paidClaim(w);
    await decide(w, app,
      { decision: 'reject', transactionId: 'TX1234567', reason: 'Not received' });
    await decide(w, app, { decision: 'cash' });
    const now = await statusOf(w, app);
    assert.equal(now.paymentStatus, 'confirmed');
    assert.equal(now.receipt.method, 'school');
  });

  it('shows payments to the Bursar’s office without the documents’ details', async () => {
    const w = world();
    await paidClaim(w);
    const res = await w.call('GET', '/admissions/payments', { staff: 'bur' });
    const [row] = (await res.json()).payments;
    assert.equal(row.payment.transactionId, 'TX1234567');
    assert.equal(row.nationalId, undefined);
    assert.equal(row.grades, undefined);
    await assert.rejects(
      w.call('GET', '/admissions/payments', { staff: 'sec' }), fails(403));
  });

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
