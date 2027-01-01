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
