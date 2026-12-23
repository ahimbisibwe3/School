import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions, cleanDraftApplications } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  form,
  letter,
  JPG,
  PDF,
  fails,
  draft,
  attach,
  submit,
} from './_admissions_helpers.js';

describe('Applying for admission', () => {
  it('offers only open intakes', async () => {
    const w = world();
    const res = await w.call('GET', '/admissions/intakes');
    assert.deepEqual((await res.json()).intakes, [{ id: 'JULY27', label: 'JULY27' }]);
    await assert.rejects(
      w.call('POST', '/admissions/applications', { json: form({ intake: 'JAN27' }) }),
      fails(409));
  });

  it('needs the photo and a document, then tells the Registrar once', async () => {
    const w = world();
    const app = await draft(w);
    await assert.rejects(submit(w, app), fails(409));
    await attach(w, app);
    const { reference } = await (await submit(w, app)).json();
    assert.match(reference, /^CONFIGSCH-\d{4}-\d{6}$/);
    assert.equal((await (await submit(w, app)).json()).reference, reference);
    const record = w.store.get(`admission_applications/${app.id}`);
    assert.equal(record.status, 'submitted');
    assert.equal(record.paymentStatus, 'unpaid');
    assert.equal(record.draftSince, undefined);
    const notices = [...w.store].filter(([p]) => p.startsWith('notices/'));
    assert.deepEqual(notices.map(([, n]) => n.toUid), ['reg']);
  });

  it('lets only the token holder change a draft, and nobody after submitting', async () => {
    const w = world();
    const app = await draft(w);
    const path = `/admissions/applications/${app.id}/photo?name=me.jpg`;
    await assert.rejects(w.call('PUT', path, { bytes: JPG, token: 'guess' }), fails(404));
    await attach(w, app);
    await submit(w, app);
    await assert.rejects(w.call('PUT', path, { bytes: JPG, token: app.token }), fails(409));
  });

  it('refuses disguised and oversized files', async () => {
    const w = world();
    const { id, token } = await draft(w);
    const base = `/admissions/applications/${id}/documents`;
    await assert.rejects(
      w.call('POST', `${base}?name=a.pdf`, { bytes: JPG, token }), fails(415));
    await assert.rejects(
      w.call('POST', `${base}?name=a.exe`, { bytes: PDF, token }), fails(415));
    const big = new Uint8Array(3 * 1024 * 1024 + 1);
    big.set(PDF);
    await assert.rejects(
      w.call('POST', `${base}?name=a.pdf`, { bytes: big, token }), fails(413));
  });

  it('limits repeat applications from one phone', async () => {
    const w = world();
    for (let i = 0; i < 3; i++) await draft(w);
    await assert.rejects(draft(w), fails(429));
  });

  it('shows status only with the matching phone number', async () => {
    const w = world();
    const app = await draft(w);
    await attach(w, app);
    const { reference } = await (await submit(w, app)).json();
    const check = (number) =>
      w.call('POST', '/admissions/status', { json: { reference, phone: number } });
    const shown = await (await check('0700000001')).json();
    assert.equal(shown.status, 'submitted');
    assert.equal(shown.application.fullName, 'Test Applicant');
    assert.equal(shown.application.documents, 1);
    assert.equal(shown.application.tokenHash, undefined);
    await assert.rejects(check('0700000009'), fails(404));
  });

  it('gives an applicant their own photo, and only theirs', async () => {
    const w = world();
    const app = await draft(w);
    await attach(w, app);
    const { reference } = await (await submit(w, app)).json();
    const get = (number) =>
      w.call('POST', '/admissions/photo', { json: { reference, phone: number } });
    const mine = await get('0700000001');
    assert.equal(mine.status, 200);
    assert.ok((await mine.arrayBuffer()).byteLength > 0);
    await assert.rejects(get('0700000009'), fails(404));
  });

  it('shows applications and files to the Registrar’s office only', async () => {
    const w = world();
    const app = await draft(w);
    const document = await attach(w, app);
    await submit(w, app);
    for (const staff of ['reg', 'sec']) {
      const res = await w.call('GET', '/admissions/applications', { staff });
      const [row] = (await res.json()).applications;
      assert.equal(row.fullName, 'Test Applicant');
      assert.equal(row.tokenHash, undefined);
    }
    const list = `/admissions/applications/${app.id}/files`;
    const { files } = await (await w.call('GET', list, { staff: 'sec' })).json();
    assert.deepEqual(files.map((f) => f.name).sort(), ['me.jpg', 'payment.png', 'uce.pdf']);
    await assert.rejects(w.call('GET', list, { staff: 'bur' }), fails(403));
    const file = `${list}/${document.file}`;
    assert.equal((await w.call('GET', file, { staff: 'reg' })).status, 200);
    for (const path of [file, '/admissions/applications']) {
      await assert.rejects(w.call('GET', path, { staff: 'bur' }), fails(403));
    }
  });

  it('notes the student an application became, once', async () => {
    const w = world();
    const app = await draft(w);
    await attach(w, app);
    await submit(w, app);
    w.store.set('students/s1', { admissionNumber: 'ADM-1' });
    w.store.set('students/s2', { admissionNumber: 'ADM-2' });
    await w.call('POST', `/admissions/applications/${app.id}/interview`,
      { json: { result: 'passed' }, staff: 'reg' });
    const admit = (admissionNumber, staff = 'reg') => w.call('POST',
      `/admissions/applications/${app.id}/admitted`,
      { json: { admissionNumber, offer: letter }, staff });
    await assert.rejects(admit('ADM-1', 'bur'), fails(403));
    await assert.rejects(admit('ADM-9'), fails(409));
    await admit('adm-1', 'sec');
    await admit('ADM-1');
    await assert.rejects(admit('ADM-2'), fails(409));
    assert.equal(
      w.store.get(`admission_applications/${app.id}`).admittedNumber, 'ADM-1');
  });

  it('cleans up day-old drafts and their files, not submitted ones', async () => {
    const w = world();
    const old = await draft(w);
    await attach(w, old);
    w.store.get(`admission_applications/${old.id}`).draftSince = new Date(0);
    const fresh = await draft(w);
    assert.equal(await cleanDraftApplications(w.env, w.tools), 1);
    assert.equal(w.store.has(`admission_applications/${old.id}`), false);
    assert.equal(w.store.has(`admission_applications/${fresh.id}`), true);
    assert.equal(w.env.objects.size, 0);
  });
});
