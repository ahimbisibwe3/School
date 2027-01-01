// Firebase Auth user admin for the activation flow (service account).
// Needs the service account to be allowed to create, edit and delete users.

import { HttpError } from './common.js';
import { serviceToken } from './service_token.js';

const SCOPE = 'https://www.googleapis.com/auth/cloud-platform';

const base = (env) =>
  `https://identitytoolkit.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}`;

async function call(env, path, body) {
  const token = await serviceToken(env, SCOPE);
  const res = await fetch(`${base(env)}${path}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (!res.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  return res.json();
}

// Returns the new account's uid.
export async function createUser(env, { email, password, displayName }) {
  const data = await call(env, '/accounts', {
    email, password, displayName, emailVerified: true,
  });
  return data.localId;
}

export async function deleteUser(env, uid) {
  await call(env, '/accounts:delete', { localId: uid });
}

// Like deleteUser, but an account that is already gone counts as deleted, so
// a repeated erasure does not fail for good.
export async function deleteUserIfExists(env, uid) {
  const token = await serviceToken(env, SCOPE);
  const res = await fetch(`${base(env)}/accounts:delete`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ localId: uid }),
  });
  if (res.ok) return;
  const error = await res.json().catch(() => ({}));
  if (res.status === 400 && /USER_NOT_FOUND/.test(error?.error?.message ?? '')) return;
  throw new HttpError(503, 'This service is unavailable. Try again.');
}

// A disabled account cannot sign in and its sessions stop refreshing.
export async function disableUser(env, uid, disabled) {
  await call(env, '/accounts:update', { localId: uid, disableUser: disabled });
}

// True when the email and password are right. Needs FIREBASE_API_KEY, the
// app's public web API key (the same one that is in the app's config).
export async function verifyPassword(env, email, password) {
  if (!env.FIREBASE_API_KEY) {
    console.error('FIREBASE_API_KEY is not set.');
    throw new HttpError(503, 'This service is unavailable. Try again.');
  }
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${env.FIREBASE_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: false }),
    },
  );
  if (res.status === 400) return false;
  if (!res.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  return true;
}

// Changes the sign-in email. Used when the Registrar has corrected the email
// on the student's record: the sign-in follows it.
export async function setEmail(env, uid, email) {
  await call(env, '/accounts:update', { localId: uid, email, emailVerified: true });
}
