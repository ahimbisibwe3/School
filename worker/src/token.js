// Checks Firebase ID tokens.

import { HttpError } from './common.js';

const JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

// ---------------------------------------------------------------- Firebase token

let jwks = { keys: [], expires: 0 };

async function signingKey(kid) {
  const find = () => jwks.keys.find((k) => k.kid === kid);
  if (Date.now() >= jwks.expires || !find()) {
    const res = await fetch(JWKS_URL);
    if (!res.ok) throw new HttpError(503, 'Could not check your sign-in. Try again.');
    const maxAge = /max-age=(\d+)/.exec(res.headers.get('cache-control') || '');
    jwks = {
      keys: (await res.json()).keys,
      expires: Date.now() + 1000 * (maxAge ? Number(maxAge[1]) : 3600),
    };
  }
  return find();
}

const b64url = (s) =>
  Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));

// Checks the token and returns all its claims (e.g. `auth_time`, the last
// time the person actually typed their password or used Google).
export async function verifyIdTokenClaims(token, projectId) {
  const bad = new HttpError(401, 'Your sign-in has expired. Sign in again.');
  let header, claims, signature, signed;
  try {
    const [h, p, s] = token.split('.');
    const decode = (part) => JSON.parse(new TextDecoder().decode(b64url(part)));
    header = decode(h);
    claims = decode(p);
    signature = b64url(s);
    signed = new TextEncoder().encode(`${h}.${p}`);
  } catch {
    throw bad;
  }
  const now = Math.floor(Date.now() / 1000);
  if (
    header.alg !== 'RS256' ||
    claims.aud !== projectId ||
    claims.iss !== `https://securetoken.google.com/${projectId}` ||
    typeof claims.sub !== 'string' || !claims.sub || claims.sub.includes('/') ||
    !(claims.exp > now) ||
    !(claims.iat <= now + 60)
  ) throw bad;

  const jwk = await signingKey(header.kid);
  if (!jwk) throw bad;
  const algorithm = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };
  const key = await crypto.subtle.importKey('jwk', jwk, algorithm, false, ['verify']);
  if (!(await crypto.subtle.verify(algorithm, key, signature, signed))) throw bad;
  return claims;
}

export async function verifyIdToken(token, projectId) {
  return (await verifyIdTokenClaims(token, projectId)).sub;
}
