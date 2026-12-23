import assert from 'node:assert/strict';
import { generateKeyPairSync, createSign } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Miniflare, Response as MfResponse } from 'miniflare';
import { encodeFields } from '../src/firestore_values.js';

const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const signing = generateKeyPairSync('rsa', { modulusLength: 2048 });
const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

// A signed-in staff member's ID token (the mocked key service vouches for it).
export function bearer(sub) {
  const now = Math.floor(Date.now() / 1000);
  const body = `${enc({ alg: 'RS256', kid: 'k1' })}.${enc({
    sub, aud: 'school-msa', iss: 'https://securetoken.google.com/school-msa',
    iat: now, exp: now + 3600,
  })}`;
  const sig = createSign('RSA-SHA256').update(body).sign(signing.privateKey).toString('base64url');
  return `${body}.${sig}`;
}
export const doc = (o, name = 'x') => ({ name, fields: encodeFields(o) });

const payment = {
  schoolPay: true, noCash: true, bankName: 'Test Bank', accountName: 'Test School',
  accountNumber: '0000000000',
};
export const published = (extra = {}) => ({
  title: 'January 2027', status: 'published', intro: 'Dear parents', closing: 'Thank you',
  payment, publishedAt: '2026-12-18T08:00:00Z', ...extra,
});
export const block = (label, total) => ({
  programType: 'certificateNursing', label, total,
  lines: [{ name: 'Tuition', amount: total }],
  plan: { startMinimum: 1000, instalments: [{ amount: 500, due: '2027-03-01' }], clearBy: 'before exams' },
  requirements: [{ id: 'r1', name: 'Surgical gloves', quantity: '2 boxes' }],
});

export const RECORD = {
  paymentNumber: 'PN12345', admissionNumber: 'JAN26/U028/MCK/001', name: 'Mary Achieng',
  programType: 'certificateNursing', year: 1, semester: 1, tuition: 1000, paid: 400,
};
const BASE = {
  // The signed-in student (uid `stu`) and the records behind the link.
  'student_links/stu': {
    studentId: 's1', admissionNumber: 'JAN26/U028/MCK/001', admissionKey: 'JAN26_U028_MCK_001',
  },
  'students/s1': { admissionNumber: 'JAN26/U028/MCK/001', name: 'Mary Achieng', status: 'active' },
  'student_bio/JAN26_U028_MCK_001': {
    dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
    primarySchool: 'Pece Primary School', secondarySchool: '',
  },
};
// What the mocked Firestore holds; each test sets `store.docs` and `store.circulars`.
export const store = { docs: {}, circulars: [], attempts: {} };
export const reset = (docs = {}, circulars = []) => {
  store.docs = { ...BASE, ...docs }; store.circulars = circulars; store.attempts = {};
};

async function outbound(request) {
  const url = new URL(request.url);
  if (url.hostname === 'oauth2.googleapis.com') {
    return MfResponse.json({ access_token: 'svc', expires_in: 3600 });
  }
  if (url.hostname === 'www.googleapis.com') {
    return MfResponse.json({ keys: [{ ...signing.publicKey.export({ format: 'jwk' }), kid: 'k1' }] });
  }
  // Staff records are read as the staff member, everything else as the service.
  if (!url.pathname.includes('/documents/staff/')) {
    assert.equal(request.headers.get('authorization'), 'Bearer svc');
  }
  const path = decodeURIComponent(url.pathname.split('/documents')[1]);
  if (path === ':commit') {
    const t = (await request.json()).writes[0].transform;
    store.attempts[t.document] = (store.attempts[t.document] || 0) +
      Number(t.fieldTransforms[0].increment.integerValue);
    return MfResponse.json({ writeResults: [{ transformResults: [
      { integerValue: String(store.attempts[t.document]) }] }] });
  }
  if (path.endsWith(':runQuery')) {
    const q = (await request.json()).structuredQuery;
    const from = q.from[0].collectionId;
    if (from === 'circulars') {
      const want = q.where.fieldFilter.value.stringValue; // the status asked for
      return MfResponse.json(store.circulars.filter(([, c]) => c.status === want)
        .map(([id, c]) => ({ document: doc(c, `circulars/${id}`) })));
    }
    if (from === 'circular_issued') {
      const want = q.where.fieldFilter.value.stringValue; // the payment code asked for
      return MfResponse.json(Object.entries(store.docs)
        .filter(([path, d]) => path.startsWith('circular_issued/') && d.paymentNumber === want)
        .map(([path, d]) => ({ document: doc(d, path) })));
    }
    if (from === 'circular_reminders') {
      const want = q.where.fieldFilter.value.stringValue; // the payment code asked for
      return MfResponse.json(Object.entries(store.docs)
        .filter(([path, d]) => path.startsWith('circular_reminders/') && d.paymentNumber === want)
        .map(([path, d]) => ({ document: doc(d, path) })));
    }
    const code = q.where.fieldFilter.value.stringValue;
    return MfResponse.json(code === 'PN12345' || code === RECORD.admissionNumber ? [{ document: doc(RECORD, 'a/PN12345_Y1S1') }] : [{}]);
  }
  const head = path.slice(1).match(/^circulars\/([^/]+)$/);
  if (head) {
    const hit = store.circulars.find(([id]) => id === head[1]);
    return hit ? MfResponse.json(doc(hit[1], path.slice(1))) : new MfResponse('{}', { status: 404 });
  }
  const found = store.docs[path.slice(1)];
  return found ? MfResponse.json(doc(found)) : new MfResponse('{}', { status: 404 });
}

export function startWorker() {
  return new Miniflare({
    modules: true,
    modulesRules: [{ type: 'ESModule', include: ['**/*.js'] }],
    scriptPath: fileURLToPath(new URL('../src/index.js', import.meta.url)),
    compatibilityDate: '2026-08-01',
    bindings: {
      FIREBASE_PROJECT_ID: 'school-msa',
      FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
        client_email: 'svc@example.com',
        private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
      }),
    },
    r2Buckets: ['BUCKET'],
    outboundService: outbound,
  });
}

// A signed-in student's request: no payment code and no guardian questions.
export const mine = () => ({});
export const studentAuth = () => ({ Authorization: `Bearer ${bearer('stu')}` });

// A student's own issued circular, as the Bursar gives it: a frozen copy.
export const issuedBuilt = (extra = {}) => ({
  semester: '2027-01', paymentNumber: 'PN12345', kind: 'built',
  classKey: 'certificateNursing_Y1S2', issuedAt: '2027-01-02T08:00:00Z', corrections: [],
  snapshot: {
    title: 'January 2027', intro: 'Dear parents', closing: 'Thank you', payment: published().payment,
    class: block('Next class', 2000000),
    dates: { reportingDate: '2027-01-24', reportingTime: '17:00', note: 'Bring your ID' },
    balance: {
      tuitionClear: false, tuitionBehind: 150000, requirementsClear: false,
      requirementsBehind: [{ name: 'Brooms', quantity: 2 }],
    },
  },
  ...extra,
});
export const ISSUED = 'circular_issued/2027-01_PN12345';
