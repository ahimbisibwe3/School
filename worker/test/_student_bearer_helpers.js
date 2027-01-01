import { before, after, beforeEach } from 'node:test';
import { generateKeyPairSync, createSign } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Miniflare, Response as MfResponse } from 'miniflare';

const PROJECT = 'school-msa';

const signing = generateKeyPairSync('rsa', { modulusLength: 2048 });

const service = generateKeyPairSync('rsa', { modulusLength: 2048 });

const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

const NOW = () => Math.floor(Date.now() / 1000);

function token(sub, claims = {}) {
  const now = NOW();
  const body = `${enc({ alg: 'RS256', kid: 'k1' })}.${enc({
    sub, aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`,
    iat: now, exp: now + 3600, ...claims,
  })}`;
  return `${body}.${createSign('RSA-SHA256').update(body).sign(signing.privateKey).toString('base64url')}`;
}

// A student with a live PIN session by default.
const pinned = (uid, claims = {}) => ({
  Authorization: `Bearer ${token(uid, { pinUntil: NOW() + 3600, ...claims })}`,
});

// A guardian session for one of the students above (custom-token claims).
const guardianHeaders = (uid) => {
  const n = uid.replace('s', '00');
  return { Authorization: `Bearer ${token(`g_${key(n)}`, { guardianOf: key(n), guardianOfId: `id${uid.slice(1)}` })}` };
};

const value = (v) => typeof v === 'number' ? { integerValue: String(v) }
  : typeof v === 'boolean' ? { booleanValue: v }
  : Array.isArray(v) ? { arrayValue: { values: v.map(value) } }
  : typeof v === 'object' ? { mapValue: { fields: encodeFields(v) } }
  : { stringValue: v };

const encodeFields = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, value(v)]));

const doc = (o, name = 'x') => ({ name, fields: encodeFields(o) });

const num = (n) => `JAN26/U028/CCN/${n}`;

const key = (n) => `JAN26_U028_CCN_${n}`;

const student = (n, status = 'active', programType = 'certificateNursing') =>
  ({ admissionNumber: num(n), status, programType });

let docs;

 // path -> record
let students;

 // id -> record
let fees;

 // admissionNumber -> rows
let userTokenReads;

 // Firestore reads made with anything but the service account
let attempts;

const link = (id, n) => ({ studentId: id, admissionNumber: num(n), admissionKey: key(n) });

async function outbound(request) {
  const url = new URL(request.url);
  if (url.hostname === 'www.googleapis.com') {
    return MfResponse.json({ keys: [{ ...signing.publicKey.export({ format: 'jwk' }), kid: 'k1' }] });
  }
  if (url.hostname === 'oauth2.googleapis.com') {
    return MfResponse.json({ access_token: 'svc', expires_in: 3600 });
  }
  const path = decodeURIComponent(url.pathname.split('/documents')[1]);
  if (request.headers.get('authorization') !== 'Bearer svc') userTokenReads.push(path);
  if (path === ':commit') {
    const t = (await request.json()).writes[0].transform;
    attempts[t.document] = (attempts[t.document] || 0) +
      Number(t.fieldTransforms[0].increment.integerValue);
    return MfResponse.json({ writeResults: [{ transformResults: [value(attempts[t.document])] }] });
  }
  if (path.endsWith(':runQuery')) {
    const q = (await request.json()).structuredQuery;
    const collection = q.from[0].collectionId;
    const wanted = q.where?.fieldFilter?.value?.stringValue;
    if (collection === 'students') {
      const id = Object.keys(students).find((i) => students[i].admissionNumber === wanted);
      return MfResponse.json(id ? [{ document: doc(students[id], `x/${id}`) }] : [{}]);
    }
    if (collection === 'payments') {
      return MfResponse.json([{ document: doc({
        amount: 400, method: 'bank', reference: 'R1',
        recordedBy: 'bursar1', preparedBy: 'assistant1',
      }) }]);
    }
    if (collection === 'student_fees') {
      const field = q.where.fieldFilter.field.fieldPath;
      const rows = (fees || []).filter((r) => r[field] === wanted);
      return MfResponse.json(rows.length
        ? rows.map((r, i) => ({ document: doc(r, `x/${wanted}_${i}`) })) : [{}]);
    }
    return MfResponse.json([{}]);
  }
  const found = docs[path.slice(1)];
  return found ? MfResponse.json(doc(found)) : new MfResponse('{}', { status: 404 });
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

beforeEach(async () => {
  userTokenReads = [];
  attempts = {};
  students = {
    id1: student('001'),
    id2: student('002', 'active', 'certificateMidwifery'),
    id3: student('003', 'suspended'),
    id4: student('004', 'retake'),
    id5: student('005', 'pushedBack'),
    id6: student('006', 'graduated'),
  };
  fees = [
    { paymentNumber: 'PN1001', admissionNumber: num('001'), name: 'Mary Achieng',
      programType: 'certificateNursing', year: 1, semester: 1, tuition: 1000, paid: 1000 },
    { paymentNumber: 'PN1002', admissionNumber: num('002'), name: 'Ruth Akello',
      programType: 'certificateMidwifery', year: 1, semester: 1, tuition: 1000, paid: 1000 },
    { paymentNumber: 'PN1006', admissionNumber: num('006'), name: 'Grace Auma',
      programType: 'certificateNursing', year: 1, semester: 1, tuition: 1000, paid: 200 },
  ];
  docs = {
    'staff/reg': { role: 'registrar', status: 'active' },
    'staff/bursar1': { name: 'Grace Namuli', role: 'bursar' },
    'staff/assistant1': { name: 'Peter Okello', role: 'bursarAssistant' },
    'subjects/anatomy': { programType: 'certificateNursing' },
    'student_links/s1': link('id1', '001'),
    'student_links/s2': link('id2', '002'),
    'student_links/s3': link('id3', '003'),
    'student_links/s4': link('id4', '004'),
    'student_links/s5': link('id5', '005'),
    'student_links/s6': link('id6', '006'),
    'student_links/ghost': link('nope', '099'),
    [`student_link_owners/${key('001')}`]: { uid: 's1' },
    [`student_link_owners/${key('002')}`]: { uid: 's2' },
    [`uhpab_results/${key('001')}`]: {
      units: { u1: { subjectName: 'CN 111 Anatomy', year: 1, semester: 1, mark: 61 } },
      publishedUnits: ['u1'],
      documents: {
        d1: { name: 'slip.pdf', title: 'Slip', published: true },
        d2: { name: 'draft.pdf', title: 'Draft', published: false },
      },
    },
    [`uhpab_results/${key('002')}`]: {
      units: { u1: { subjectName: 'CM 111', year: 1, semester: 1, mark: 70 } },
      publishedUnits: ['u1'], documents: {},
    },
  };
  for (const [id, record] of Object.entries(students)) docs[`students/${id}`] = record;
  const bucket = await mf.getR2Bucket('BUCKET');
  await bucket.put('subjects/anatomy/content/a.pdf', 'notes');
  await bucket.put(`uhpab/${key('001')}/d1/slip.pdf`, 'slip');
  await bucket.put(`uhpab/${key('001')}/d2/draft.pdf`, 'draft');
});

const send = async (pathname, init) => fetch(new URL(pathname, await mf.ready), init);

const status = async (pathname, init) => {
  const res = await send(pathname, init);
  await res.arrayBuffer();
  return res.status;
};

const FILE = '/files/subjects/anatomy/content/a.pdf';

const post = (pathname, headers, body) =>
  send(pathname, { method: 'POST', headers, body: JSON.stringify(body) });

export {
  PROJECT,
  signing,
  service,
  enc,
  NOW,
  token,
  pinned,
  guardianHeaders,
  value,
  encodeFields,
  doc,
  num,
  key,
  student,
  docs,
  students,
  fees,
  userTokenReads,
  attempts,
  link,
  outbound,
  mf,
  send,
  status,
  FILE,
  post,
};
