import { generateKeyPairSync, createSign } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Miniflare, Response as MfResponse } from 'miniflare';

export const PROJECT = 'school-msa';
const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
export function token(sub) {
  const now = Math.floor(Date.now() / 1000);
  const body = `${enc({ alg: 'RS256', kid: 'k1' })}.${enc({
    sub, aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`,
    iat: now, exp: now + 3600,
  })}`;
  return `${body}.${createSign('RSA-SHA256').update(body).sign(privateKey).toString('base64url')}`;
}

const doc = (o) => ({
  fields: Object.fromEntries(Object.entries(o).map(([k, v]) => [k, Array.isArray(v)
    ? { arrayValue: { values: v.map((s) => ({ stringValue: s })) } }
    : { stringValue: v }])),
});
export const DOCS = {
  'staff/money': { role: 'bursar', status: 'active' },
  'staff/boss': { role: 'deputyPrincipal', status: 'active' },
  'staff/guard': { role: 'staffMember', status: 'active' },
  'staff/t1': { role: 'staffMember', roles: ['tutor'], status: 'active' },
  'staff/t3': { role: 'staffMember', roles: ['tutor'], status: 'suspended' },
};

// Like the Firestore rules: published posts are open, others only to the
// author or a moderator; a missing post is refused.
async function outbound(request) {
  const url = new URL(request.url);
  if (url.hostname === 'www.googleapis.com') {
    return MfResponse.json({ keys: [{ ...publicKey.export({ format: 'jwk' }), kid: 'k1' }] });
  }
  const path = url.pathname.split('/documents/')[1];
  const found = DOCS[path];
  const auth = request.headers.get('authorization');
  const uid = auth && JSON.parse(Buffer.from(auth.split('.')[1], 'base64url')).sub;
  const hidden = path.startsWith('public_posts/') &&
    (!found || (found.status !== 'published' && ![found.authorId, 'boss'].includes(uid)));
  if (hidden) return new MfResponse('{}', { status: 403 });
  return found ? MfResponse.json(doc(found)) : new MfResponse('{}', { status: 404 });
}

let mf;
export function startWorker() {
  mf = new Miniflare({
    modules: true,
    modulesRules: [{ type: 'ESModule', include: ['**/*.js'] }],
    scriptPath: fileURLToPath(new URL('../src/index.js', import.meta.url)),
    compatibilityDate: '2026-08-01',
    r2Buckets: ['BUCKET'],
    bindings: { FIREBASE_PROJECT_ID: PROJECT },
    outboundService: outbound,
  });
}
export const stopWorker = () => mf.dispose();

export const status = async (method, path, uid, body) => {
  const res = await fetch(new URL(`/files/public/${path}`, await mf.ready), {
    method, body, headers: uid ? { Authorization: `Bearer ${token(uid)}` } : {},
  });
  await res.arrayBuffer();
  return res.status;
};
