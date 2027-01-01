import assert from 'node:assert/strict';
import { admissionKey } from '../src/student_account.js';

const env = { FIREBASE_PROJECT_ID: 'test-project', STUDENT_PIN_KEY: 'test-pin-key' };

const now = () => Math.floor(Date.now() / 1000);

const NUMBER = 'ADM-JULY26-DNE-024';

const KEY = admissionKey(NUMBER);

const baseDocs = () => ({
  'students/s1': { name: 'Mary Anne Banda', admissionNumber: NUMBER, programType: 'dne', status: 'active' },
  [`student_bio/${KEY}`]: { dateOfBirth: '2001-05-14' },
  'staff/reg': { status: 'active', role: 'registrar' },
  'staff/tutorish': { status: 'active', role: 'bursar' },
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
        .map(([path, doc]) => ({ id: path.split('/')[1], ...doc }));
    },
  };
  return { tools, state, store };
}

const post = (body) => new Request('https://worker.example/x', {
  method: 'POST',
  headers: { Authorization: 'Bearer token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const get = () => new Request('https://worker.example/x', {
  headers: { Authorization: 'Bearer token' },
});

const good = { admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', dateOfBirth: '2001-05-14' };

async function failsWith(promise, status) {
  await assert.rejects(promise, (e) => e.status === status);
}

// A student account already tied to its number (what activation leaves behind).
const link = (w, uid = 'uid-1') => {
  w.store.set(`student_links/${uid}`, {
    studentId: 's1', admissionNumber: NUMBER, admissionKey: KEY, linkedAt: new Date(),
  });
  w.store.set(`student_link_owners/${KEY}`, { uid });
};

export {
  env,
  now,
  NUMBER,
  KEY,
  baseDocs,
  world,
  post,
  get,
  good,
  failsWith,
  link,
};
