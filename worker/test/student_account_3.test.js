import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { endSession, unlink } from '../src/student_account.js';
import {
  env,
  NUMBER,
  KEY,
  world,
  post,
  get,
  failsWith,
  link,
} from './_student_account_helpers.js';

describe('unlinking', () => {
  it('lets the Registrar free a number', async () => {
    const w = world();
    link(w);
    w.store.set('student_pins/uid-1', { hash: 'x' });
    w.state.who = 'reg';
    await unlink(post({ admissionNumber: NUMBER.toLowerCase() }), env, w.tools);
    assert.ok(!w.store.has('student_links/uid-1'));
    assert.ok(!w.store.has('student_pins/uid-1'));
    assert.ok(!w.store.has(`student_link_owners/${KEY}`));
    assert.equal(w.tools.claims['uid-1'], 0);
  });

  it('is only for the Registrar and the Principal level', async () => {
    const w = world();
    link(w);
    w.state.who = 'tutorish';
    await failsWith(unlink(post({ admissionNumber: NUMBER }), env, w.tools), 403);
    w.state.who = 'uid-1';
    await failsWith(unlink(post({ admissionNumber: NUMBER }), env, w.tools), 403);
  });

  it('says so when the number is not linked', async () => {
    const w = world();
    w.state.who = 'reg';
    await failsWith(unlink(post({ admissionNumber: NUMBER }), env, w.tools), 404);
  });
});

describe('signing out', () => {
  it('clears the session claim', async () => {
    const w = world();
    link(w);
    w.tools.claims['uid-1'] = Math.floor(Date.now() / 1000) + 3600;
    const res = await endSession(post({}), env, w.tools);
    assert.equal((await res.json()).ok, true);
    assert.equal(w.tools.claims['uid-1'], 0);
  });

  it('needs a sign-in', async () => {
    const w = world();
    const noAuth = new Request('https://worker.example/x', { method: 'POST', body: '{}' });
    await failsWith(endSession(noAuth, env, w.tools), 401);
  });
});
