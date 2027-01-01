// Staff devices and personal access codes: shared helpers.
//
// Collections, written and read by this Worker only (the default-deny rule
// blocks apps):
//   access_codes/{uid}              keyed hash of the code, confirmed flag
//   staff_devices/{uid}_{deviceKey} one remembered device
//   access_attempts/{key}           failed code attempts and lockout
//
// Secret: ACCESS_CODE_KEY (`wrangler secret put ACCESS_CODE_KEY`). It keys
// every hash, so a leaked database alone cannot be used to guess codes or
// recognise devices.

import { HttpError } from './common.js';
export { keyedHash, newCode, cleanCode, validCode, sameHash } from './device_code.js';

const MAX_BODY_BYTES = 2000;

export const DEVICE_ID_PATTERN = /^[\x21-\x7e]{8,200}$/;

export async function jsonBody(request) {
  const text = await request.text();
  if (text.length > MAX_BODY_BYTES) throw new HttpError(413, 'Request is too large.');
  if (text.trim() === '') return {};
  try {
    const body = JSON.parse(text);
    if (body === null || typeof body !== 'object' || Array.isArray(body)) throw new Error();
    return body;
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
}

function bearerToken(request) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  return header.slice(7);
}

export function deviceIdFrom(body) {
  const id = body?.deviceId;
  if (typeof id !== 'string' || !DEVICE_ID_PATTERN.test(id)) {
    throw new HttpError(400, 'Invalid device.');
  }
  return id;
}

// Staff (any role, directors and tutors included), active only.
async function activeAccount(env, uid, tools) {
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status === 'active') return { uid, type: 'staff', role: staff.role };
  return null;
}

export async function signedInAccount(request, env, tools) {
  const claims = await tools.verifyIdTokenClaims(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const account = await activeAccount(env, claims.sub, tools);
  if (!account) throw new HttpError(403, 'Only active staff or tutors can use this.');
  return { ...account, claims };
}

export const registrationClosed = async (env, tools) =>
  (await tools.read(env, 'system/registration'))?.open === false;
