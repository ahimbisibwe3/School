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

const MAX_BODY_BYTES = 2000;
// No 0/O or 1/I. 32 letters, so a random byte maps evenly onto it.
const CODE_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
const CODE_LENGTH = 12;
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

// Keyed hash (HMAC-SHA256, hex) of `purpose:value`. The purpose keeps a code
// hash from ever equalling a device hash.
export async function keyedHash(env, purpose, value) {
  if (!env.ACCESS_CODE_KEY) {
    console.error('ACCESS_CODE_KEY is not set.');
    throw new HttpError(503, 'This service is unavailable. Try again.');
  }
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(env.ACCESS_CODE_KEY),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const mac = await crypto.subtle.sign(
    'HMAC', key, new TextEncoder().encode(`${purpose}:${value}`));
  return [...new Uint8Array(mac)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export function newCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(CODE_LENGTH));
  return [...bytes].map((b) => CODE_ALPHABET[b % CODE_ALPHABET.length]).join('');
}

// People may type spaces or dashes and lower case.
export function cleanCode(value) {
  return typeof value === 'string' ? value.replace(/[\s-]/g, '').toUpperCase() : '';
}

export const validCode = (code) =>
  code.length === CODE_LENGTH && [...code].every((c) => CODE_ALPHABET.includes(c));

// Constant-time comparison of two hex strings.
export function sameHash(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

export function deviceIdFrom(body) {
  const id = body?.deviceId;
  if (typeof id !== 'string' || !DEVICE_ID_PATTERN.test(id)) {
    throw new HttpError(400, 'Invalid device.');
  }
  return id;
}

// Staff (any role, directors included) or tutor, active only.
async function activeAccount(env, uid, tools) {
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status === 'active') return { uid, type: 'staff', role: staff.role };
  const tutor = await tools.read(env, `tutors/${uid}`);
  if (tutor?.status === 'active') return { uid, type: 'tutor', role: 'tutor' };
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
