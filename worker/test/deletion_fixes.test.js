import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runDeletionJob } from '../src/account_deletion_job.js';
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

test('erased and reinstated staff leave the daily query', async () => {
  const old = new Date(0).toISOString();
  const rows = [
    { id: 'gone', role: 'staffMember', status: 'terminated', deletionRequestedAt: old,
      terminatedAt: old, deletionDueAt: old },
    { id: 'back', role: 'staffMember', status: 'active', deletionDueAt: old },
  ];
  const merged = {};
  const deleted = [];
  await runDeletionJob(env, {
    query: async (_e, _p, q) => (q.from[0].collectionId === 'staff' ? rows : []),
    mergeDocument: async (_e, path, data) => { merged[path] = data; },
    deleteDocuments: async (_e, paths) => deleted.push(...paths),
    updateDocuments: async () => {},
    deleteUser: async () => {},
  });
  assert.equal(merged['staff/gone'].deletionDueAt, null);
  assert.equal(merged['staff/back'].deletionDueAt, null);
  assert.ok(deleted.includes('staff_applications/gone'));
});
