// A Firebase custom token, signed with the service account. The app signs in
// with it (signInWithCustomToken); the claims then show up in its ID token.

import { HttpError } from './common.js';

const AUDIENCE =
  'https://identitytoolkit.googleapis.com/google.identity.identitytoolkit.v1.IdentityToolkit';

const encode = (bytes) =>
  btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const encodeJson = (o) => encode(new TextEncoder().encode(JSON.stringify(o)));

export async function createCustomToken(env, uid, claims, seconds = 3600) {
  if (!env.FIREBASE_SERVICE_ACCOUNT) throw new HttpError(503, 'This service is not set up yet.');
  const account = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, '');
  const key = await crypto.subtle.importKey(
    'pkcs8', Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign']);
  const now = Math.floor(Date.now() / 1000);
  const body = `${encodeJson({ alg: 'RS256', typ: 'JWT' })}.${encodeJson({
    iss: account.client_email, sub: account.client_email, aud: AUDIENCE,
    iat: now, exp: now + seconds, uid, claims,
  })}`;
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(body));
  return `${body}.${encode(signature)}`;
}
