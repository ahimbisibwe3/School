// Raw Firestore REST calls with the service account.

import { HttpError, firestoreBase } from './common.js';
import { serviceToken } from './service_token.js';

export async function firestore(env, path, init = {}) {
  const res = await fetch(`${firestoreBase(env)}${path}`, {
    ...init,
    headers: {
      Authorization: `Bearer ${await serviceToken(env)}`,
      'Content-Type': 'application/json',
    },
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  return res.json();
}

export async function serviceFirestoreRequest(env, path, init = {}) {
  const token = await serviceToken(env);
  return fetch(`${firestoreBase(env)}${path}`, {
    ...init,
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
  });
}
