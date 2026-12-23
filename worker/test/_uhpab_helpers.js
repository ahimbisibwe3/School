import { it, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPairSync, createSign } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Miniflare, Response as MfResponse } from 'miniflare';

const PROJECT = 'school-msa';

const signing = generateKeyPairSync('rsa', { modulusLength: 2048 });

const service = generateKeyPairSync('rsa', { modulusLength: 2048 });

const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

function token(sub, claims = {}) {
  const now = Math.floor(Date.now() / 1000);
  // Every test account has a live PIN session; it only matters to students.
  const body = `${enc({ alg: 'RS256', kid: 'k1' })}.${enc({
    sub, aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`,
    iat: now, exp: now + 3600, pinUntil: now + 3600, ...claims,
  })}`;
  return `${body}.${createSign('RSA-SHA256').update(body).sign(signing.privateKey).toString('base64url')}`;
}

const value = (v) => typeof v === 'number' ? { integerValue: String(v) }
  : typeof v === 'boolean' ? { booleanValue: v }
  : Array.isArray(v) ? { arrayValue: { values: v.map(value) } }
  : typeof v === 'object' ? { mapValue: { fields: encodeFields(v) } }
  : { stringValue: v };

const encodeFields = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, value(v)]));

const doc = (o, name = 'x') => ({ name, fields: encodeFields(o) });

const ADMISSION_NUMBER = 'JAN26/U028/CCN/001';

const KEY = 'JAN26_U028_CCN_001';

const unit = (mark, published) =>
  ({ subjectName: 'CN 111 Anatomy', year: 1, semester: 1, mark, published });

let docs;

let fees;

async function outbound(request) {
  const url = new URL(request.url);
  if (url.hostname === 'www.googleapis.com') {
    return MfResponse.json({ keys: [{ ...signing.publicKey.export({ format: 'jwk' }), kid: 'k1' }] });
  }
  if (url.hostname === 'oauth2.googleapis.com') {
    return MfResponse.json({ access_token: 'svc', expires_in: 3600 });
  }
  const path = decodeURIComponent(url.pathname.split('/documents')[1]);
  if (path === ':runQuery') {
    const q = (await request.json()).structuredQuery;
    const wanted = q.where.fieldFilter.value.stringValue;
    assert.equal(request.headers.get('authorization'), 'Bearer svc');
    return MfResponse.json(wanted === ADMISSION_NUMBER && fees.length
      ? fees.map((f) => ({ document: doc({ admissionNumber: ADMISSION_NUMBER, ...f }) })) : [{}]);
  }
  // Private records are read with the service account only.
  if (!path.startsWith('/staff/')) {
    assert.equal(request.headers.get('authorization'), 'Bearer svc');
  }
  const found = docs[path.slice(1)];
  return found ? MfResponse.json(doc(found)) : new MfResponse('{}', { status: 404 });
}

function setFees(value) {
  fees = value;
}

let mf;

before(() => {
  mf = new Miniflare({
    modules: true,
    modulesRules: [{ type: 'ESModule', include: ['**/*.js'] }],
    scriptPath: fileURLToPath(new URL('../src/index.js', import.meta.url)),
    compatibilityDate: '2026-08-01',
    r2Buckets: ['BUCKET'],
    bindings: {
      FIREBASE_PROJECT_ID: PROJECT,
      FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
        client_email: 'svc@example.com',
        private_key: service.privateKey.export({ type: 'pkcs8', format: 'pem' }),
      }),
    },
    outboundService: outbound,
  });
});

after(() => mf.dispose());

beforeEach(() => {
  fees = [{ tuition: 1000000, paid: 1000000 }];
  docs = {
    // Students sign in with an account tied to a number by the Worker's claim.
    'student_links/stu': { studentId: 's1', admissionNumber: ADMISSION_NUMBER, admissionKey: KEY },
    'students/s1': { admissionNumber: ADMISSION_NUMBER, status: 'active', programType: 'certificateNursing' },
    'student_links/gone': { studentId: 'g1', admissionNumber: 'GONE/1', admissionKey: 'N_GONE/1' },
    'students/g1': { admissionNumber: 'GONE/1', status: 'terminated', programType: 'certificateNursing' },
    'staff/reg': { role: 'registrar', status: 'active' },
    'staff/boss': { role: 'principal', status: 'active' },
    'staff/money': { role: 'bursar', status: 'active' },
    'staff/regasst': { role: 'staffMember', status: 'active', roles: ['registrarAssistant'] },
    'staff/bursarasst': { role: 'staffMember', status: 'active', roles: ['bursarAssistant'] },
    'staff/askari': { role: 'staffMember', status: 'active', roles: [] },
    [`uhpab_results/${KEY}`]: {
      units: { s1: unit(45, true), s2: unit(80, false) },
      publishedUnits: ['s1'],
      documents: {
        d1: { name: 'slip.pdf', title: 'Slip', published: true },
        d2: { name: 'draft.pdf', title: 'Draft', published: false },
      },
    },
  };
});

// A signed-in student asks; a typed number is never read. `uid` null sends no
// token at all.
const results = async (uid = 'stu', typed) => {
  const res = await fetch(new URL('/uhpab', await mf.ready), {
    method: 'POST',
    headers: uid ? { Authorization: `Bearer ${token(uid)}` } : {},
    body: JSON.stringify(typed ? { admissionNumber: typed } : {}),
  });
  return { status: res.status, body: await res.json() };
};

const file = async (method, path, { uid, admissionNumber, body } = {}) => {
  const headers = {};
  if (uid) headers.Authorization = `Bearer ${token(uid)}`;
  // Old number-only header: no longer read by the Worker.
  if (admissionNumber) headers['X-Admission-Number'] = admissionNumber;
  const res = await fetch(new URL(`/files/uhpab/${path}`, await mf.ready), { method, body, headers });
  await res.arrayBuffer();
  return res.status;
};

export {
  PROJECT,
  signing,
  service,
  enc,
  token,
  value,
  encodeFields,
  doc,
  ADMISSION_NUMBER,
  KEY,
  unit,
  docs,
  fees,
  outbound,
  setFees,
  mf,
  results,
  file,
};
