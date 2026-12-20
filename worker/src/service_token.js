// The service account access token, cached per scope.

import { HttpError } from './common.js';

const tokenCache = new Map();

const encode = (bytes) =>
  btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const encodeJson = (o) => encode(new TextEncoder().encode(JSON.stringify(o)));

export async function serviceToken(
  env,
  scope = 'https://www.googleapis.com/auth/datastore',
) {
  if (!env.FIREBASE_SERVICE_ACCOUNT) throw new HttpError(503, 'This service is not set up yet.');
  const account = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const cached = tokenCache.get(scope);
  if (cached?.email === account.client_email && Date.now() < cached.expires) {
    return cached.token;
  }

  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, '');
  const key = await crypto.subtle.importKey(
    'pkcs8', Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign'],
  );
  const now = Math.floor(Date.now() / 1000);
  const body = `${encodeJson({ alg: 'RS256', typ: 'JWT' })}.${encodeJson({
    iss: account.client_email,
    scope,
    aud: 'https://oauth2.googleapis.com/token',
    iat: now, exp: now + 3600,
  })}`;
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(body));
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${body}.${encode(signature)}`,
    }),
  });
  if (!res.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  const data = await res.json();
  tokenCache.set(scope, {
    token: data.access_token,
    email: account.client_email,
    expires: Date.now() + 1000 * (data.expires_in - 60),
  });
  return data.access_token;
}
