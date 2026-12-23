import assert from 'node:assert/strict';
import { deviceCode, recordKind, resetDevice } from '../src/account_kind.js';
import { admissionKey } from '../src/student_account.js';
import { keyedHash } from '../src/device_common.js';

const env = {
  FIREBASE_PROJECT_ID: 'test-project',
  STUDENT_PIN_KEY: 'test-pin-key',
  ACCESS_CODE_KEY: 'test-access-key',
};

const now = () => Math.floor(Date.now() / 1000);

const NUMBER = 'ADM-JULY26-DNE-024';

const NEXT = 'ADM-JAN27-DNE-003';

const KEY = admissionKey(NUMBER);

const DEVICE = 'device-0001';

const code = async () => deviceCode(await keyedHash(env, 'device', DEVICE));

const baseDocs = () => ({
  'students/s1': { name: 'Mary Anne Banda', admissionNumber: NUMBER, setNumber: 6 },
  [`student_bio/${KEY}`]: { dateOfBirth: '2001-05-14' },
  'student_fees/f1': { admissionNumber: NUMBER, paymentNumber: 'PAY1' },
  'staff/reg': { status: 'active', role: 'registrar' },
  'staff/boss': { status: 'active', role: 'principal' },
  'staff/burs': { status: 'active', role: 'bursar' },
});

// An in-memory Firestore plus the Worker's tools. `who` is the signed-in uid.
function world(docs = baseDocs()) {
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

const post = (body) => new Request('https://worker.example/x', {
  method: 'POST',
  headers: { Authorization: 'Bearer token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const fails = (promise, status) => assert.rejects(promise, (e) => e.status === status);

const record = (w, uid, kind, deviceId = DEVICE) => {
  w.state.who = uid;
  return recordKind(post({ deviceId, kind }), env, w.tools);
};

const reset = async (w, uid) => {
  w.state.who = uid;
  return resetDevice(post({ deviceCode: await code() }), env, w.tools);
};

const link = (w) => {
  w.store.set('student_links/uid-1', { studentId: 's1', admissionNumber: NUMBER, admissionKey: KEY });
  w.store.set(`student_link_owners/${KEY}`, { uid: 'uid-1' });
};

const reenter = (w) => {
  w.store.set('students/s1', { ...w.store.get('students/s1'), movedTo: NEXT, movedToId: 's2' });
  w.store.set('students/s2', { name: 'Mary Anne Banda', admissionNumber: NEXT });
};

export {
  env,
  now,
  NUMBER,
  NEXT,
  KEY,
  DEVICE,
  code,
  baseDocs,
  world,
  post,
  fails,
  record,
  reset,
  link,
  reenter,
};
