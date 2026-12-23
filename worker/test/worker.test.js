import { describe, it, after } from 'node:test';
import assert from 'node:assert/strict';
import {
  other,
  token,
  send,
  as,
  admissionNumber,
  call,
  status,
} from './_worker_helpers.js';

describe('upload', () => {
  it('lets an assigned tutor upload, and never overwrite', async () => {
    assert.equal(await status('PUT', '1_Week 3 notes.pdf', as('t1'), 'hello'), 201);
    assert.equal(await status('PUT', '1_Week 3 notes.pdf', as('t2'), 'replaced'), 409);
    const res = await call('GET', '1_Week 3 notes.pdf', as('t1'));
    assert.equal(await res.text(), 'hello');
    assert.equal(res.headers.get('content-type'), 'application/pdf');
  });
  it('lets only the registrar upload; the principal and deputy view', async () => {
    assert.equal(await status('PUT', 'a.docx', as('reg'), 'x'), 201);
    assert.equal(await status('PUT', 'b.docx', as('boss'), 'x'), 403);
    assert.equal(await status('PUT', 'd.docx', as('deputy'), 'x'), 403);
    assert.equal(await status('GET', 'a.docx', as('boss')), 200);
    assert.equal(await status('GET', 'a.docx', as('deputy')), 200);
  });
  it('refuses everyone else', async () => {
    assert.equal(await status('PUT', 'b.pdf', {}, 'x'), 401);
    assert.equal(await status('PUT', 'b.pdf', as('stranger'), 'x'), 403);
    assert.equal(await status('PUT', 'b.pdf', as('money'), 'x'), 403);
    assert.equal(await status('PUT', 'b.pdf', as('oldDeputy'), 'x'), 403);
    assert.equal(await status('PUT', 'b.pdf', as('t3'), 'x'), 403);
    assert.equal(await status('PUT', 'b.pdf', as('t1'), 'x', 'other-subject'), 403);
    assert.equal(await status('PUT', 'b.pdf', admissionNumber('001'), 'x'), 401);
  });
  it('refuses other file types and empty files', async () => {
    for (const name of ['v.mp4', 'p.exe', 'noext', 'x.constructor']) {
      assert.equal(await status('PUT', name, as('t1'), 'x'), 415, name);
    }
    assert.equal(await status('PUT', 'e.pdf', as('t1'), ''), 411);
  });
  it('refuses files over the limit', async () => {
    const big = new Uint8Array(95 * 1024 * 1024 + 1);
    assert.equal(await status('PUT', 'big.pdf', as('t1'), big), 413);
  });
});

describe('sign-in tokens', () => {
  const bearer = (t) => ({ Authorization: `Bearer ${t}` });
  it('rejects forged, expired and foreign tokens', async () => {
    for (const bad of [
      'junk',
      token('boss', {}, other.privateKey),
      token('boss', { exp: 1 }),
      token('boss', { aud: 'another-project' }),
      token('boss', { iss: 'https://evil.example' }),
    ]) assert.equal(await status('GET', 'a.docx', bearer(bad)), 401);
  });
});

// Students use their own account (student_bearer.test.js). A bare number in
// the old header opens nothing, whoever it names.
describe('admission number header', () => {
  it('is not read: every request without a sign-in is refused', async () => {
    for (const n of ['001', '007', '009', '999']) {
      assert.equal(await status('GET', 'a.docx', admissionNumber(n)), 401, n);
    }
    assert.equal(await status('DELETE', 'a.docx', admissionNumber('001')), 401);
  });
  it('does not widen a sign-in: a staff token with the header is judged as staff', async () => {
    assert.equal(await status('GET', 'a.docx', { ...as('money'), ...admissionNumber('001') }), 403);
  });
});

describe('delete', () => {
  it('only the uploader or an admin may delete', async () => {
    assert.equal(await status('PUT', 'd.pdf', as('t1'), 'x'), 201);
    assert.equal(await status('DELETE', 'd.pdf', as('t2')), 403);
    assert.equal(await status('DELETE', 'd.pdf', as('t1')), 204);
    assert.equal(await status('GET', 'd.pdf', as('t1')), 404);
    assert.equal(await status('DELETE', 'd.pdf', as('t1')), 204);
    assert.equal(await status('DELETE', 'd.pdf', as('boss')), 403);
    assert.equal(await status('DELETE', 'd.pdf', as('deputy')), 403);
  });
});

describe('delete after a handover', () => {
  it('the file belongs to whoever the record says, not the original uploader', async () => {
    // t1 uploaded it; the Registrar handed it to t2.
    assert.equal(await status('PUT', 'handed.pdf', as('t1'), 'x'), 201);
    assert.equal(await status('DELETE', 'handed.pdf', as('t1')), 403);
    assert.equal(await status('DELETE', 'handed.pdf', as('t3')), 403);
    assert.equal(await status('DELETE', 'handed.pdf', as('t2')), 204);
    assert.equal(await status('GET', 'handed.pdf', as('t2')), 404);
  });

  it('a file the school holds can be deleted by the registrar only', async () => {
    assert.equal(await status('PUT', 'held.pdf', as('t1'), 'x'), 201);
    assert.equal(await status('DELETE', 'held.pdf', as('t1')), 403);
    assert.equal(await status('DELETE', 'held.pdf', as('boss')), 403);
    assert.equal(await status('DELETE', 'held.pdf', as('reg')), 204);
  });

  it('the registrar can delete a handed-over file too', async () => {
    assert.equal(await status('PUT', 'handed.pdf', as('t1'), 'x'), 201);
    assert.equal(await status('DELETE', 'handed.pdf', as('reg')), 204);
  });
});

describe('paths and CORS', () => {
  it('only serves subject content paths', async () => {
    for (const p of ['/', '/files/secret.pdf', '/files/subjects/a/content/x/y.pdf',
      '/files/subjects/a/content/%2F.pdf']) {
      const res = await send(p, { headers: as('boss') });
      assert.equal(res.status, 404, p);
    }
  });
  it('allows only listed website origins', async () => {
    const ask = (origin) => call('OPTIONS', 'a.pdf', { Origin: origin });
    assert.equal((await ask('https://site.example')).headers.get('access-control-allow-origin'), 'https://site.example');
    assert.equal((await ask('https://evil.example')).headers.get('access-control-allow-origin'), null);
  });
});
