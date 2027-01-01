import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { admissions, cleanDraftApplications } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';
import {
  world,
  form,
  clearLetter,
  JPG,
  PDF,
  fails,
  draft,
  attach,
  submit,
} from './_admissions_helpers.js';

describe('Applying for admission', () => {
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
      { json: { result: 'passed', score: 72 }, staff: 'reg' });
    const admit = (admissionNumber, staff = 'reg') => {
      clearLetter(w, app);
      return w.call('POST', `/admissions/applications/${app.id}/admitted`,
        { json: { admissionNumber }, staff });
    };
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
