import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions, cleanDraftApplications } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  JPG,
  PDF,
  PNG,
  fails,
  draft,
  submit,
  momo,
  paidClaim,
  decide,
  statusOf,
} from './_admissions_helpers.js';

describe('Payment screenshot', () => {
  const noProof = async (w) => {
    const app = await draft(w);
    const base = `/admissions/applications/${app.id}`;
    await w.call('PUT', `${base}/photo?name=me.jpg`, { bytes: JPG, token: app.token });
    await w.call('POST', `${base}/documents?name=uce.pdf`, { bytes: PDF, token: app.token });
    return { app, base };
  };

  it('is needed to submit a mobile money payment, not a payment at school', async () => {
    const w = world();
    const { app, base } = await noProof(w);
    await assert.rejects(submit(w, app, momo()), fails(409));
    assert.equal(w.store.has('admission_transactions/mtn_TX1234567'), false);
    await submit(w, app, { method: 'school' });
    assert.equal(w.store.get(`admission_applications/${app.id}`).status, 'submitted');
  });

  it('must be a real JPG or PNG picture, and replaces the last one', async () => {
    const w = world();
    const { app, base } = await noProof(w);
    for (const [name, bytes, status] of [
      ['pay.pdf', PDF, 415], ['pay.png', JPG, 415], ['pay.exe', PNG, 415],
    ]) {
      await assert.rejects(
        w.call('PUT', `${base}/proof?name=${name}`, { bytes, token: app.token }), fails(status));
    }
    await assert.rejects(w.call('PUT', `${base}/proof?name=pay.png`,
      { bytes: new Uint8Array(4 * 1024 * 1024).fill(0x89), token: app.token }), fails(413));
    await w.call('PUT', `${base}/proof?name=one.png`, { bytes: PNG, token: app.token });
    await w.call('PUT', `${base}/proof?name=two.png`, { bytes: PNG, token: app.token });
    const files = (await (await w.call('GET', `${base}/files`, { staff: 'reg' })).json()).files;
    assert.equal(files.filter((f) => f.file === 'payment').length, 1);
    assert.equal(files.find((f) => f.file === 'payment').name, 'two.png');
    // It is not counted among the academic documents.
    assert.equal(files.filter((f) => f.file.startsWith('doc-')).length, 1);
  });

  it('only the token holder adds one, and only while the application is a draft', async () => {
    const w = world();
    const { app, base } = await noProof(w);
    await assert.rejects(
      w.call('PUT', `${base}/proof?name=p.png`, { bytes: PNG, token: 'wrong' }), fails(404));
    await assert.rejects(w.call('PUT', `${base}/proof?name=p.png`, { bytes: PNG }), fails(404));
    await w.call('PUT', `${base}/proof?name=p.png`, { bytes: PNG, token: app.token });
    await submit(w, app, momo());
    await assert.rejects(
      w.call('PUT', `${base}/proof?name=q.png`, { bytes: PNG, token: app.token }), fails(409));
  });

  it('is shown to the Bursar’s and Registrar’s offices only', async () => {
    const w = world();
    const app = await paidClaim(w);
    const url = `/admissions/applications/${app.id}/proof`;
    for (const staff of ['bur', 'reg', 'sec']) {
      const res = await w.call('GET', url, { staff });
      assert.equal(res.status, 200);
      assert.equal(res.headers.get('Cache-Control'), 'private, no-store');
    }
    await assert.rejects(w.call('GET', url), fails(401));
    w.store.set('staff/cook', { id: 'cook', status: 'active', role: 'staffMember', roles: [] });
    await assert.rejects(w.call('GET', url, { staff: 'cook' }), fails(403));
    // Not by applicants, and not through the Registrar's file list for the Bursar.
    await assert.rejects(
      w.call('GET', `/admissions/applications/${app.id}/files/payment`, { staff: 'bur' }), fails(403));
  });

  it('is removed when the Bursar refuses the payment, and a new one is needed', async () => {
    const w = world();
    const app = await paidClaim(w);
    await decide(w, app,
      { decision: 'reject', transactionId: 'TX1234567', reason: 'Not received' });
    assert.equal(w.env.objects.has(`admissions/${app.id}/payment`), false);
    const resend = { json: { reference: app.reference, phone: '0700000001',
      ...momo({ transactionId: 'TX7654321' }) } };
    await assert.rejects(w.call('POST', '/admissions/payment', resend), fails(409));
    assert.equal(w.store.has('admission_transactions/mtn_TX7654321'), false);
    const headers = { 'X-Application-Reference': app.reference, 'X-Application-Phone': '0700000001' };
    await w.call('PUT', '/admissions/payment-proof?name=new.png', { bytes: PNG, headers });
    await w.call('POST', '/admissions/payment', resend);
    assert.equal((await statusOf(w, app)).paymentStatus, 'awaiting');
    assert.equal(w.env.objects.get(`admissions/${app.id}/payment`).customMetadata.name, 'new.png');
  });

  it('is sent again only by the applicant, and not once the payment is confirmed', async () => {
    const w = world();
    const app = await paidClaim(w);
    const mine = { 'X-Application-Reference': app.reference, 'X-Application-Phone': '0700000001' };
    const wrong = { ...mine, 'X-Application-Phone': '0700000099' };
    await assert.rejects(
      w.call('PUT', '/admissions/payment-proof?name=x.png', { bytes: PNG, headers: wrong }), fails(404));
    await assert.rejects(
      w.call('PUT', '/admissions/payment-proof?name=x.pdf', { bytes: PDF, headers: mine }), fails(415));
    await decide(w, app, { decision: 'confirm', transactionId: 'TX1234567' });
    await assert.rejects(
      w.call('PUT', '/admissions/payment-proof?name=x.png', { bytes: PNG, headers: mine }), fails(409));
  });

  it('is deleted with an abandoned draft', async () => {
    const w = world();
    const { app } = await noProof(w);
    await w.call('PUT', `/admissions/applications/${app.id}/proof?name=p.png`, { bytes: PNG, token: app.token });
    w.store.get(`admission_applications/${app.id}`).draftSince = new Date(Date.now() - 25 * 3600 * 1000);
    await cleanDraftApplications(w.env, w.tools);
    assert.equal([...w.env.objects.keys()].some((k) => k.startsWith(`admissions/${app.id}/`)), false);
  });
});
