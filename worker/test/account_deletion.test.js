import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { requestDeletion, DELETION_DAYS, FORMER_NAME } from '../src/account_deletion.js';
import { runDeletionJob } from '../src/account_deletion_job.js';

const env = { FIREBASE_PROJECT_ID: 'test-project' };
const DAY = 24 * 60 * 60 * 1000;
const nowSeconds = () => Math.floor(Date.now() / 1000);

// Dates are stored as ISO text, as the Worker reads them back.
const plain = (data) =>
  Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, v instanceof Date ? v.toISOString() : v]),
  );

function toolsFor(docs, { authTime = nowSeconds(), failAuth = false } = {}) {
  const store = new Map(Object.entries(docs));
  const deletedUsers = [];
  return {
    store,
    deletedUsers,
    verifyIdTokenClaims: async () => ({ sub: 'uid-1', auth_time: authTime }),
    read: async (_e, path) => store.get(path) ?? null,
    mergeDocument: async (_e, path, data) =>
      store.set(path, { ...store.get(path), ...plain(data) }),
    updateDocuments: async (_e, items) => {
      for (const { path, data } of items) store.set(path, { ...store.get(path), ...plain(data) });
    },
    deleteDocuments: async (_e, paths) => paths.forEach((p) => store.delete(p)),
    deleteUser: async (_e, uid) => {
      if (failAuth) throw new Error('auth down');
      deletedUsers.push(uid);
    },
    query: async (_e, parent, q) => {
      const collection = q.from[0].collectionId;
      const prefix = parent ? `${parent.slice(1)}/${collection}/` : `${collection}/`;
      const { field, op, value } = q.where?.fieldFilter ?? {};
      return [...store.entries()]
        .filter(([path]) => path.startsWith(prefix) && !path.slice(prefix.length).includes('/'))
        .filter(([, doc]) => {
          if (!field) return true;
          if (op === 'EQUAL') return doc[field.fieldPath] === value.stringValue;
          return doc[field.fieldPath] <= value.timestampValue;
        })
        .map(([path, doc]) => ({ id: path.split('/').pop(), ...doc }));
    },
  };
}

const ask = () => new Request('https://worker.example/account/delete-request', {
  method: 'POST',
  headers: { Authorization: 'Bearer token' },
});

const member = { status: 'active', role: 'staffMember', name: 'Amina K', email: 'a@x.org', phone: '0700' };
const files = {
  'content_items/f1': { uploadedByTutorId: 'uid-1', fileName: 'Notes.pdf' },
  'content_items/f2': { uploadedByTutorId: 'other', fileName: 'Other.pdf' },
};

describe('POST /account/delete-request', () => {
  it('holds the files, ends the account and sets a date 30 days on', async () => {
    const tools = toolsFor({ 'staff/uid-1': member, ...files });
    const res = await requestDeletion(ask(), env, tools);
    const { dueAt } = await res.json();
    const staff = tools.store.get('staff/uid-1');
    assert.equal(staff.status, 'terminated');
    assert.equal(staff.terminationReason, 'resigned');
    assert.equal(staff.terminatedAt, staff.deletionRequestedAt);
    assert.equal(dueAt, staff.deletionDueAt);
    const days = (Date.parse(dueAt) - Date.parse(staff.deletionRequestedAt)) / DAY;
    assert.equal(days, DELETION_DAYS);
    assert.equal(tools.store.get('content_items/f1').heldBySchool, true);
    assert.equal(tools.store.get('content_items/f1').formerTutorName, 'Amina K');
    assert.equal(tools.store.get('content_items/f2').heldBySchool, undefined);
  });

  it('refuses the senior roles', async () => {
    for (const role of ['director', 'principal', 'deputyPrincipal', 'registrar', 'bursar']) {
      const tools = toolsFor({ 'staff/uid-1': { ...member, role } });
      await assert.rejects(requestDeletion(ask(), env, tools), (e) => e.status === 403);
      assert.equal(tools.store.get('staff/uid-1').status, 'active');
    }
  });

  it('needs a password or Google check in the last five minutes', async () => {
    const tools = toolsFor({ 'staff/uid-1': member }, { authTime: nowSeconds() - 3600 });
    await assert.rejects(requestDeletion(ask(), env, tools), (e) => e.status === 403);
    assert.equal(tools.store.get('staff/uid-1').status, 'active');
  });

  it('refuses an account that is not active', async () => {
    const tools = toolsFor({ 'staff/uid-1': { ...member, status: 'suspended' } });
    await assert.rejects(requestDeletion(ask(), env, tools), (e) => e.status === 403);
  });
});

describe('the daily erasure job', () => {
  const later = new Date(Date.now() + (DELETION_DAYS + 1) * DAY);

  async function requested(extra = {}) {
    const tools = toolsFor({
      'staff/uid-1': member,
      ...files,
      'access_codes/uid-1': { hash: 'h' },
      'access_attempts/uid_uid-1': { failures: 1 },
      'profiles/uid-1': { photo: 'blob' },
      'staff_devices/d1': { uid: 'uid-1' },
      'staff_devices/d2': { uid: 'someone-else' },
      'notification_devices/uid-1/tokens/t1': { token: 'x' },
      ...extra,
    });
    await requestDeletion(ask(), env, tools);
    return tools;
  }

  it('leaves an account alone until its date', async () => {
    const tools = await requested();
    assert.deepEqual(await runDeletionJob(env, tools), { erased: 0 });
    assert.equal(tools.store.get('staff/uid-1').email, 'a@x.org');
    assert.deepEqual(tools.deletedUsers, []);
  });

  it('erases the login and personal details, and keeps the school records', async () => {
    const tools = await requested();
    assert.deepEqual(await runDeletionJob(env, tools, later), { erased: 1 });
    const staff = tools.store.get('staff/uid-1');
    assert.equal(staff.name, FORMER_NAME);
    assert.equal(staff.email, '');
    assert.equal(staff.phone, '');
    assert.ok(staff.erasedAt);
    assert.equal(staff.role, 'staffMember');
    assert.deepEqual(tools.deletedUsers, ['uid-1']);
    for (const gone of ['access_codes/uid-1', 'access_attempts/uid_uid-1', 'profiles/uid-1',
      'staff_devices/d1', 'notification_devices/uid-1/tokens/t1']) {
      assert.equal(tools.store.has(gone), false, gone);
    }
    assert.equal(tools.store.has('staff_devices/d2'), true);
    const file = tools.store.get('content_items/f1');
    assert.equal(file.heldBySchool, true);
    assert.equal(file.formerTutorName, FORMER_NAME);
  });

  it('does not erase twice', async () => {
    const tools = await requested();
    await runDeletionJob(env, tools, later);
    assert.deepEqual(await runDeletionJob(env, tools, later), { erased: 0 });
    assert.equal(tools.deletedUsers.length, 1);
  });

  it('skips a reinstated person', async () => {
    const tools = await requested();
    tools.store.set('staff/uid-1', { ...tools.store.get('staff/uid-1'), status: 'active' });
    assert.deepEqual(await runDeletionJob(env, tools, later), { erased: 0 });
    assert.equal(tools.store.get('staff/uid-1').email, 'a@x.org');
  });

  it('skips someone terminated again after the request', async () => {
    const tools = await requested();
    const staff = tools.store.get('staff/uid-1');
    tools.store.set('staff/uid-1', { ...staff, terminatedAt: '2099-01-01T00:00:00.000Z' });
    assert.deepEqual(await runDeletionJob(env, tools, later), { erased: 0 });
  });

  it('keeps the personal details and tries again when the sign-in cannot be removed', async () => {
    const tools = await requested();
    const failing = { ...tools, deleteUser: async () => { throw new Error('auth down'); } };
    assert.deepEqual(await runDeletionJob(env, failing, later), { erased: 0 });
    assert.equal(tools.store.get('staff/uid-1').email, 'a@x.org');
    assert.deepEqual(await runDeletionJob(env, tools, later), { erased: 1 });
  });
});
