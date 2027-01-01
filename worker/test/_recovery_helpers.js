import assert from 'node:assert/strict';
import { cancelAccess, issueCodeForOther } from '../src/recovery.js';

const env = { FIREBASE_PROJECT_ID: 'test-project', ACCESS_CODE_KEY: 'test-key' };

const now = () => Math.floor(Date.now() / 1000);

// An in-memory Firestore: a map of path -> plain object. `caller` is who the
// token belongs to.
function toolsFor(docs = {}, caller = 'principal-1') {
  const store = new Map(Object.entries(docs));
  const matches = (doc, filter) => {
    if (!filter) return true;
    const { field, op, value } = filter.fieldFilter;
    if (op === 'IN') {
      return value.arrayValue.values.map((v) => v.stringValue).includes(doc[field.fieldPath]);
    }
    return doc[field.fieldPath] === value.stringValue;
  };
  return {
    store,
    verifyIdTokenClaims: async () => ({ sub: caller, auth_time: now() }),
    read: async (_env, path) => store.get(path) ?? null,
    writeDocument: async (_env, path, data) => { store.set(path, data); },
    deleteDocument: async (_env, path) => { store.delete(path); },
    deleteDocuments: async (_env, paths) => { for (const p of paths) store.delete(p); },
    query: async (_env, _parent, q) => {
      const collection = q.from[0].collectionId;
      return [...store.entries()]
        .filter(([path, doc]) => path.startsWith(`${collection}/`) && matches(doc, q.where))
        .slice(0, q.limit ?? Infinity)
        .map(([path, doc]) => ({ id: path.split('/')[1], ...doc }));
    },
  };
}

const people = {
  'staff/principal-1': { status: 'active', role: 'principal' },
  'staff/deputy-1': { status: 'active', role: 'deputyPrincipal' },
  'staff/registrar-1': { status: 'active', role: 'registrar' },
  'staff/bursar-1': { status: 'active', role: 'bursar' },
  'staff/leading-1': { status: 'active', role: 'director', leading: true },
  'staff/director-2': { status: 'active', role: 'director', leading: false },
  'staff/tutor-1': { role: 'staffMember', roles: ['tutor'], status: 'active' },
  'staff/tutor-pending': { role: 'staffMember', roles: ['tutor'], status: 'pending' },
};

const post = (path, body) => new Request(`https://worker.example${path}`, {
  method: 'POST',
  headers: { Authorization: 'Bearer token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const issue = (tools, uid) => issueCodeForOther(post('/access-code/issue', { uid }), env, tools);

const cancel = (tools, uid) => cancelAccess(post('/access-code/cancel', { uid }), env, tools);

const failsWith = (promise, status) =>
  assert.rejects(promise, (e) => e.status === status);

const logs = (tools) =>
  [...tools.store.entries()].filter(([p]) => p.startsWith('access_code_log/')).map(([, d]) => d);

export {
  env,
  now,
  toolsFor,
  people,
  post,
  issue,
  cancel,
  failsWith,
  logs,
};
