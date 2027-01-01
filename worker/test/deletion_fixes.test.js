import { test } from 'node:test';
import assert from 'node:assert/strict';
import { unlink } from '../src/student_account.js';
import { KEY, NUMBER, env, post } from './_student_account_helpers.js';
import { attempt, issue, setup } from './_activation_shared.js';

async function activated() {
  const { w } = setup();
  const { code } = await issue(w);
  await attempt(w, code);
  return w;
}

test('a registrar reset drops a pending student deletion', async () => {
  const w = await activated();
  const { uid } = await w.tools.read(env, `student_link_owners/${KEY}`);
  await w.tools.writeDocument(env, `student_deletions/${uid}`, { dueAt: new Date() });
  await unlink(post({ admissionNumber: NUMBER }), env, w.tools);
  assert.equal(await w.tools.read(env, `student_deletions/${uid}`), null);
});

