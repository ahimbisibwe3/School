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
