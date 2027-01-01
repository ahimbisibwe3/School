import { describe, it, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { DOCS, startWorker, stopWorker, status } from './_public_worker_helpers.js';

before(() => { startWorker(); });
after(() => stopWorker());

describe('public post files', () => {
  it('lets all active staff and tutors upload under their own id', async () => {
    assert.equal(await status('PUT', 'money/p1/a.jpg', 'money', 'x'), 201);
    assert.equal(await status('PUT', 't1/p2/b.pdf', 't1', 'x'), 201);
    assert.equal(await status('PUT', 't1/p2/c.pdf', 'money', 'x'), 403);
    assert.equal(await status('PUT', 'guard/p3/a.jpg', 'guard', 'x'), 201);
    assert.equal(await status('PUT', 't3/p3/a.jpg', 't3', 'x'), 403);
    assert.equal(await status('PUT', 'x/p3/a.jpg', null, 'x'), 401);
    assert.equal(await status('PUT', 'money/p1/v.mp4', 'money', 'x'), 415);
  });
  it('shows a file only through a post that lists it', async () => {
    assert.equal(await status('GET', 'money/p1/a.jpg'), 404);
    DOCS['public_posts/p1'] = { authorId: 'money', status: 'published', attachments: ['a.jpg'] };
    DOCS['public_posts/p2'] = { authorId: 't1', status: 'pending', attachments: ['b.pdf'] };
    assert.equal(await status('GET', 'money/p1/a.jpg'), 200);
    assert.equal(await status('GET', 't1/p2/b.pdf'), 404);
    assert.equal(await status('GET', 't1/p2/b.pdf', 't1'), 200);
    assert.equal(await status('GET', 't1/p2/b.pdf', 'boss'), 200);
    assert.equal(await status('GET', 't1/p1/a.jpg'), 404);
  });
  it('never lets a posted file be deleted or replaced', async () => {
    assert.equal(await status('DELETE', 't1/p2/b.pdf', 'money'), 403);
    assert.equal(await status('DELETE', 't1/p2/b.pdf', 't1'), 409);
    assert.equal(await status('PUT', 't1/p2/b.pdf', 't1', 'new'), 409);
    assert.equal(await status('DELETE', 'money/p1/a.jpg', 'boss'), 409);
  });
  it('lets an upload be cleaned up when no post was made', async () => {
    assert.equal(await status('PUT', 't1/p9/d.pdf', 't1', 'x'), 201);
    assert.equal(await status('DELETE', 't1/p9/d.pdf', 'money'), 403);
    assert.equal(await status('DELETE', 't1/p9/d.pdf', 't1'), 204);
  });
});
