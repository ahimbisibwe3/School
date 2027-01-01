import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  cancelStudentDeletion,
  requestStudentDeletion,
  DELETION_DAYS,
} from '../src/student_deletion.js';
import { runStudentDeletionJob } from '../src/student_deletion_job.js';
import { studentStatus } from '../src/student_status.js';
import { aliasId } from '../src/student_email_common.js';

const env = { FIREBASE_PROJECT_ID: 'test-project', STUDENT_PIN_KEY: 'test-key' };
const DAY = 24 * 60 * 60 * 1000;
const nowSeconds = () => Math.floor(Date.now() / 1000);
const plain = (data) =>
  Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, v instanceof Date ? v.toISOString() : v]),
  );

const LINK = {
  studentId: 's1', admissionNumber: 'ADM-1', admissionKey: 'ADM-1',
  username: 'amina', aliasEmail: 'amina@example.org',
};

const account = () => ({
  'student_links/uid-1': LINK,
  'student_link_owners/ADM-1': { uid: 'uid-1' },
  'student_pins/uid-1': { hash: 'h' },
  'student_profiles/ADM-1': { photo: 'blob' },
  'student_usernames/amina': { uid: 'uid-1' },
  'account_kinds/uid-1': { kind: 'student' },
  'notification_devices/uid-1/tokens/t1': { token: 'x' },
  // the school's records, which must stay
  'students/s1': { name: 'Amina K', status: 'active' },
  'student_contacts/ADM-1': { phone: '0700', guardianName: 'G' },
  'student_bio/ADM-1': { officialPhoto: 'blob' },
});

async function toolsFor(docs, { authTime = nowSeconds(), failAuth = false } = {}) {
  const store = new Map(Object.entries(docs));
  store.set(`student_email_aliases/${await aliasId(env, LINK.aliasEmail)}`, { uid: 'uid-1' });
  const deletedUsers = [];
  return {
    store,
    deletedUsers,
    verifyIdTokenClaims: async () => ({ sub: 'uid-1', auth_time: authTime }),
    setPinClaim: async () => {},
    read: async (_e, path) => store.get(path) ?? null,
    writeDocument: async (_e, path, data) => { store.set(path, plain(data)); },
    deleteDocument: async (_e, path) => { store.delete(path); },
    deleteDocuments: async (_e, paths) => paths.forEach((p) => store.delete(p)),
    deleteUser: async (_e, uid) => {
      if (failAuth) throw new Error('auth down');
      deletedUsers.push(uid);
    },
    query: async (_e, parent, q) => {
      const collection = q.from[0].collectionId;
      const prefix = parent ? `${parent.slice(1)}/${collection}/` : `${collection}/`;
      const f = q.where?.fieldFilter;
      return [...store.entries()]
        .filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'))
        .filter(([, doc]) => !f || doc[f.field.fieldPath] <= f.value.timestampValue)
        .map(([path, doc]) => ({ id: path.split('/').pop(), ...doc }));
    },
  };
}

const call = (path) => new Request(`https://worker.example${path}`, {
  method: 'POST',
  headers: { Authorization: 'Bearer token' },
});
const status = () => new Request('https://worker.example/student/status', {
  headers: { Authorization: 'Bearer token' },
});

describe('POST /student/delete-request and /student/delete-cancel', () => {
  it('sets a date 30 days on and keeps the account working', async () => {
    const tools = await toolsFor(account());
    const { dueAt } = await (await requestStudentDeletion(call('/x'), env, tools)).json();
    const saved = tools.store.get('student_deletions/uid-1');
    assert.equal(saved.dueAt, dueAt);
    assert.equal((Date.parse(saved.dueAt) - Date.parse(saved.requestedAt)) / DAY, DELETION_DAYS);
    assert.ok(tools.store.has('student_links/uid-1'));
    assert.equal(tools.deletedUsers.length, 0);
    const shown = await (await studentStatus(status(), env, tools)).json();
    assert.equal(shown.deletionDueAt, dueAt);
  });

  it('can be cancelled', async () => {
    const tools = await toolsFor(account());
    await requestStudentDeletion(call('/x'), env, tools);
    await cancelStudentDeletion(call('/y'), env, tools);
    assert.equal(tools.store.has('student_deletions/uid-1'), false);
    assert.deepEqual(await runStudentDeletionJob(env, tools, new Date(Date.now() + 40 * DAY)), { erased: 0 });
    assert.equal((await (await studentStatus(status(), env, tools)).json()).deletionDueAt, null);
  });

  it('needs a password or Google check in the last five minutes', async () => {
    const tools = await toolsFor(account(), { authTime: nowSeconds() - 3600 });
    await assert.rejects(requestStudentDeletion(call('/x'), env, tools), (e) => e.status === 403);
    assert.equal(tools.store.has('student_deletions/uid-1'), false);
  });

  it('refuses an account with no student link, such as a guardian session', async () => {
    const docs = account();
    delete docs['student_links/uid-1'];
    const tools = await toolsFor(docs);
    await assert.rejects(requestStudentDeletion(call('/x'), env, tools), (e) => e.status === 403);
  });
});

describe('the daily student erasure job', () => {
  const later = () => new Date(Date.now() + (DELETION_DAYS + 1) * DAY);

  it('leaves an account alone until its date', async () => {
    const tools = await toolsFor(account());
    await requestStudentDeletion(call('/x'), env, tools);
    assert.deepEqual(await runStudentDeletionJob(env, tools), { erased: 0 });
    assert.ok(tools.store.has('student_links/uid-1'));
  });

  it('erases the account and what the student added, and keeps the school records', async () => {
    const tools = await toolsFor(account());
    await requestStudentDeletion(call('/x'), env, tools);
    assert.deepEqual(await runStudentDeletionJob(env, tools, later()), { erased: 1 });
    assert.deepEqual(tools.deletedUsers, ['uid-1']);
    for (const gone of ['student_links/uid-1', 'student_link_owners/ADM-1', 'student_pins/uid-1',
      'student_profiles/ADM-1', 'student_usernames/amina', 'account_kinds/uid-1',
      'notification_devices/uid-1/tokens/t1', 'student_deletions/uid-1',
      `student_email_aliases/${await aliasId(env, LINK.aliasEmail)}`]) {
      assert.equal(tools.store.has(gone), false, gone);
    }
    for (const kept of ['students/s1', 'student_contacts/ADM-1', 'student_bio/ADM-1']) {
      assert.equal(tools.store.has(kept), true, kept);
    }
  });

  it('does not free a number that another account owns', async () => {
    const docs = { ...account(), 'student_link_owners/ADM-1': { uid: 'someone-else' } };
    const tools = await toolsFor(docs);
    await requestStudentDeletion(call('/x'), env, tools);
    await runStudentDeletionJob(env, tools, later());
    assert.equal(tools.store.get('student_link_owners/ADM-1').uid, 'someone-else');
  });

  it('tidies up when the Registrar already unlinked the account', async () => {
    const tools = await toolsFor(account());
    await requestStudentDeletion(call('/x'), env, tools);
    tools.store.delete('student_links/uid-1');
    assert.deepEqual(await runStudentDeletionJob(env, tools, later()), { erased: 1 });
    assert.equal(tools.store.has('student_deletions/uid-1'), false);
  });

  it('keeps everything and tries again when the sign-in cannot be removed', async () => {
    const tools = await toolsFor(account());
    await requestStudentDeletion(call('/x'), env, tools);
    const failing = { ...tools, deleteUser: async () => { throw new Error('auth down'); } };
    assert.deepEqual(await runStudentDeletionJob(env, failing, later()), { erased: 0 });
    assert.ok(tools.store.has('student_links/uid-1'));
    assert.deepEqual(await runStudentDeletionJob(env, tools, later()), { erased: 1 });
  });
});
