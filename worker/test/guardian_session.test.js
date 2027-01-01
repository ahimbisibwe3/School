import assert from 'node:assert/strict';
import { test } from 'node:test';
import { generateKeyPairSync, createVerify } from 'node:crypto';
import { guardianSession } from '../src/guardian_session.js';
import { createCustomToken } from '../src/custom_token.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

function setup() {
  const w = world();
  w.store.set(`student_link_owners/${KEY}`, { uid: 'u-1' });
  w.store.set('student_links/u-1', { studentId: 's1', admissionKey: KEY, loginEmail: 'adm@students.school.invalid' });
  w.tools.verifyPassword = async (_e, email, password) =>
    email === 'adm@students.school.invalid' && password === 'right-pass';
  w.tools.customToken = async (_e, uid, claims) => JSON.stringify({ uid, claims });
  return w;
}

const enter = (w, over = {}) => guardianSession(post({
  admissionNumber: NUMBER, fullNames: 'Banda  mary ANNE', password: 'right-pass', ...over,
}), env, w.tools);

test('right number, names and password give a read-only guardian session', async () => {
  const w = setup();
  const { token } = await (await enter(w)).json();
  const { uid, claims } = JSON.parse(token);
  assert.equal(uid, `g_${KEY}`);
  assert.deepEqual(claims, { guardianOf: KEY, guardianOfId: 's1' });
});

test('the parent name the office saved goes into the session', async () => {
  const w = setup();
  w.store.set(`student_contacts/${KEY}`, { guardianName: '  Mr Okello  ' });
  const { token } = await (await enter(w)).json();
  assert.equal(JSON.parse(token).claims.guardianName, 'Mr Okello');
});

test('every failure is the same refusal', async () => {
  const w = setup();
  const results = [];
  for (const over of [{ password: 'wrong' }, { fullNames: 'Mary Banda' }, { admissionNumber: 'NOPE-1' }]) {
    try { await enter(w, over); } catch (e) { results.push([e.status, e.message]); }
  }
  assert.equal(results.length, 3);
  assert.ok(results.every(([s, m]) => s === 403 && m === results[0][1]));
});

test('a student with no account yet, or a reset one, has no guardian access', async () => {
  const w = setup();
  w.store.delete(`student_link_owners/${KEY}`);
  await failsWith(enter(w), 403);
});

test('wrong passwords are counted and locked out', async () => {
  const w = setup();
  for (let i = 0; i < 10; i++) await failsWith(enter(w, { password: 'wrong' }), 403);
  await failsWith(enter(w), 429);
});

test('the custom token is signed by the service account with the claims', async () => {
  const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const e = {
    FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
      client_email: 'svc@x.iam', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
    }),
  };
  const token = await createCustomToken(e, 'g_K', { guardianOf: 'K' });
  const [h, p, sig] = token.split('.');
  assert.ok(createVerify('RSA-SHA256').update(`${h}.${p}`).verify(publicKey, Buffer.from(sig, 'base64url')));
  const body = JSON.parse(Buffer.from(p, 'base64url'));
  assert.equal(body.uid, 'g_K');
  assert.deepEqual(body.claims, { guardianOf: 'K' });
  assert.match(body.aud, /IdentityToolkit$/);
  assert.equal(body.iss, 'svc@x.iam');
});
