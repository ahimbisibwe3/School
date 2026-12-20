import assert from 'node:assert/strict';
import { registerDevice } from '../src/devices.js';

const env = { FIREBASE_PROJECT_ID: 'test-project', ACCESS_CODE_KEY: 'test-key' };

const DEVICE = 'android-device-id-0001';

const now = () => Math.floor(Date.now() / 1000);

// An in-memory Firestore: a map of path -> plain object.
function toolsFor({ docs = {}, claims = {} } = {}) {
  const store = new Map(Object.entries(docs));
  return {
    store,
    verifyIdTokenClaims: async () => ({ sub: 'uid-1', auth_time: now(), ...claims }),
    read: async (_env, path) => store.get(path) ?? null,
    writeDocument: async (_env, path, data) => { store.set(path, data); },
    deleteDocument: async (_env, path) => { store.delete(path); },
    query: async (_env, _parent, q) => {
      const collection = q.from[0].collectionId;
      const { field, value } = q.where.fieldFilter;
      return [...store.entries()]
        .filter(([path, doc]) =>
          path.startsWith(`${collection}/`) && doc[field.fieldPath] === value.stringValue)
        .map(([path, doc]) => ({ id: path.split('/')[1], ...doc }));
    },
  };
}

const staff = { 'staff/uid-1': { status: 'active', role: 'registrar' } };

const closed = { 'system/registration': { open: false } };

const post = (body, path = '/x') => new Request(`https://worker.example${path}`, {
  method: 'POST',
  headers: { Authorization: 'Bearer token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const get = (headers = {}) => new Request('https://worker.example/x', {
  headers: { Authorization: 'Bearer token', ...headers },
});

const register = (tools, body = {}) => registerDevice(
  post({ deviceId: DEVICE, platform: 'android', name: 'Phone', ...body }), env, tools);

async function failsWith(promise, status) {
  await assert.rejects(promise, (e) => e.status === status);
}

export {
  env,
  DEVICE,
  now,
  toolsFor,
  staff,
  closed,
  post,
  get,
  register,
  failsWith,
};
