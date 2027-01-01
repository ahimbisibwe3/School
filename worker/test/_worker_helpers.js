import { it, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPairSync, createSign } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Miniflare, Response as MfResponse } from 'miniflare';

const PROJECT = 'school-msa';

const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });

const other = generateKeyPairSync('rsa', { modulusLength: 2048 });

const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

function token(sub, claims = {}, key = privateKey) {
  const now = Math.floor(Date.now() / 1000);
  const body = `${enc({ alg: 'RS256', kid: 'k1' })}.${enc({
    sub, aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`,
    iat: now, exp: now + 3600, ...claims,
  })}`;
  return `${body}.${createSign('RSA-SHA256').update(body).sign(key).toString('base64url')}`;
}

const doc = (o) => ({
  fields: Object.fromEntries(
    Object.entries(o).map(([k, v]) => [
      k,
      typeof v === 'boolean' ? { booleanValue: v } : { stringValue: v },
    ]),
  ),
});

const DOCS = {
  'staff/boss': { role: 'principal', status: 'active' },
  'staff/money': { role: 'bursar', status: 'active' },
  'staff/deputy': { role: 'deputyPrincipal', status: 'active' },
  'staff/oldDeputy': { role: 'deputyPrincipal', status: 'suspended' },
  'staff/reg': { role: 'registrar', status: 'active' },
  'staff/t1': { role: 'staffMember', roles: ['tutor'], status: 'active' },
  'staff/t2': { role: 'staffMember', roles: ['tutor'], status: 'active' },
  'staff/t3': { role: 'staffMember', roles: ['tutor'], status: 'suspended' },
  'tutor_assignments/t1_anatomy': { tutorId: 't1' },
  'tutor_assignments/t2_anatomy': { tutorId: 't2' },
  'tutor_assignments/t3_anatomy': { tutorId: 't3' },
  'subjects/anatomy': { programType: 'certificateNursing' },
};

// Content records by storage path: who owns the file now, and whether the
// school holds it (a leaver's file waiting to be handed to a replacement).
const CONTENT = {
  'subjects/anatomy/content/handed.pdf': { uploadedByTutorId: 't2', heldBySchool: false },
  'subjects/anatomy/content/held.pdf': { uploadedByTutorId: 't1', heldBySchool: true },
};

const STUDENTS = {
  'JAN26/U028/MCK/001': { status: 'active', programType: 'certificateNursing' },
  'JAN26/U028/MCK/003': { status: 'active', programType: 'certificateMidwifery' },
  'JAN26/U028/MCK/005': { status: 'suspended', programType: 'certificateNursing' },
  'JAN26/U028/MCK/007': { status: 'retake', programType: 'certificateNursing' },
  'JAN26/U028/MCK/009': { status: 'pushedBack', programType: 'certificateNursing' },
  'JAN26/U028/MCK/011': { status: 'archived', programType: 'certificateNursing' },
  'JAN26/U028/MCK/013': { status: 'graduated', programType: 'certificateNursing' },
  'JAN26/U028/MCK/015': { status: 'courseTerminated', programType: 'certificateNursing' },
};

async function outbound(request) {
  const url = new URL(request.url);
  if (url.hostname === 'www.googleapis.com') {
    return MfResponse.json({ keys: [{ ...publicKey.export({ format: 'jwk' }), kid: 'k1' }] });
  }
  if (url.hostname === 'oauth2.googleapis.com') {
    return MfResponse.json({ access_token: 'svc', expires_in: 3600 });
  }
  // Student, content and subject lookups are the Worker's own reads: they use
  // the service account, never the caller's token and never none at all.
  const documentPath = url.pathname.split('/documents/')[1] || '';
  if (url.pathname.endsWith(':runQuery') || documentPath.startsWith('subjects/')) {
    assert.equal(request.headers.get('authorization'), 'Bearer svc');
  }
  if (url.pathname.endsWith(':runQuery')) {
    const query = (await request.json()).structuredQuery;
    const value = query.where.fieldFilter.value.stringValue;
    const table = query.from[0].collectionId === 'content_items' ? CONTENT : STUDENTS;
    return MfResponse.json(table[value]
      ? [{ document: { name: `projects/${PROJECT}/databases/(default)/documents/x/${value}`, ...doc(table[value]) } }]
      : [{}]);
  }
  const found = DOCS[url.pathname.split('/documents/')[1]];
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
      ALLOWED_ORIGINS: 'https://site.example',
      FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
        client_email: 'svc@example.com',
        private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
      }),
    },
    outboundService: outbound,
  });
});

after(() => mf.dispose());

// Real HTTP (not dispatchFetch) so Content-Length arrives as it would in production.
const send = async (pathname, init) => fetch(new URL(pathname, await mf.ready), init);

const path = (name, subject = 'anatomy') =>
  `/files/subjects/${subject}/content/${encodeURIComponent(name)}`;

const as = (uid) => ({ Authorization: `Bearer ${token(uid)}` });

const admissionNumber = (n) => ({ 'X-Admission-Number': `JAN26/U028/MCK/${n}` });

const call = (method, name, headers = {}, body, subject) =>
  send(path(name, subject), { method, headers, body });

const status = async (...args) => {
  const res = await call(...args);
  await res.arrayBuffer();
  return res.status;
};

export {
  PROJECT,
  publicKey,
  privateKey,
  other,
  enc,
  token,
  doc,
  DOCS,
  CONTENT,
  STUDENTS,
  outbound,
  mf,
  send,
  path,
  as,
  admissionNumber,
  call,
  status,
};
