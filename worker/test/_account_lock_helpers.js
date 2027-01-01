import assert from 'node:assert/strict';
import { deviceCode, recordKind, resetDevice } from '../src/account_kind.js';
import { admissionKey } from '../src/student_account.js';
import { keyedHash } from '../src/device_common.js';

export const env = {
  FIREBASE_PROJECT_ID: 'test-project',
  STUDENT_PIN_KEY: 'test-pin-key',
  ACCESS_CODE_KEY: 'test-access-key',
};

export const now = () => Math.floor(Date.now() / 1000);

export const NUMBER = 'ADM-JULY26-DNE-024';

export const NEXT = 'ADM-JAN27-DNE-003';

export const KEY = admissionKey(NUMBER);

export const DEVICE = 'device-0001';

export const code = async () => deviceCode(await keyedHash(env, 'device', DEVICE));

export const baseDocs = () => ({
  'students/s1': { name: 'Mary Anne Banda', admissionNumber: NUMBER, setNumber: 6 },
  [`student_bio/${KEY}`]: { dateOfBirth: '2001-05-14' },
  'student_fees/f1': { admissionNumber: NUMBER, paymentNumber: 'PAY1' },
  'staff/reg': { status: 'active', role: 'registrar' },
  'staff/boss': { status: 'active', role: 'principal' },
  'staff/burs': { status: 'active', role: 'bursar' },
});

// An in-memory Firestore plus the Worker's tools. `who` is the signed-in uid.
export function world(docs = baseDocs()) {
  const store = new Map(Object.entries(docs));
  const claims = {};
  const state = { who: 'uid-1', claims: { email_verified: true } };
  const tools = {
    store,
    claims,
    verifyIdTokenClaims: async () => ({ sub: state.who, auth_time: now(), ...state.claims }),
    read: async (_e, path) => store.get(path) ?? null,
    writeDocument: async (_e, path, data) => { store.set(path, data); },
    deleteDocument: async (_e, path) => { store.delete(path); },
    createDocument: async (_e, collection, id, data) => {
      const path = `${collection}/${id}`;
      if (store.has(path)) return false;
      store.set(path, data);
      return true;
    },
    increment: async (_e, path, field, by) => {
      const next = (Number(store.get(path)?.[field]) || 0) + by;
      store.set(path, { [field]: next });
      return next;
    },
    setPinClaim: async (_e, uid, until) => { claims[uid] = until; },
    query: async (_e, _parent, q) => {
      const collection = q.from[0].collectionId;
      const { field, value } = q.where.fieldFilter;
      return [...store.entries()]
        .filter(([path, doc]) =>
          path.startsWith(`${collection}/`) && doc[field.fieldPath] === value.stringValue)
        .map(([path, doc]) => ({ id: path.split('/')[1], ...doc }))
        .slice(0, q.limit ?? Infinity);
    },
  };
  return { tools, state, store };
}

export const post = (body) => new Request('https://worker.example/x', {
  method: 'POST',
  headers: { Authorization: 'Bearer token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

export const fails = (promise, status) => assert.rejects(promise, (e) => e.status === status);

export const record = (w, uid, kind, deviceId = DEVICE) => {
  w.state.who = uid;
  return recordKind(post({ deviceId, kind }), env, w.tools);
};

export const reset = async (w, uid) => {
  w.state.who = uid;
  return resetDevice(post({ deviceCode: await code() }), env, w.tools);
};

export * from './_account_lock_helpers_part2.js';
