// Student accounts: a Firebase sign-in tied to one admission number by an
// activation code (see activation.js). Shared helpers for the student routes.
//
//   GET  /student/status    {linked}
//   POST /student/signout   clears any leftover session claim
//   POST /student/unlink    {admissionNumber}  Registrar, Principal, Deputy
//
// Collections, written and read by this Worker only:
//   student_links/{uid}              studentId, admissionNumber, admissionKey
//   student_link_owners/{admissionKey} uid (one account per number)
//   claim_attempts/{key}_{window}    attempts, counted atomically per 15 minutes
//
// Secrets: STUDENT_PIN_KEY (`wrangler secret put STUDENT_PIN_KEY`) keys the
// activation-code hashes and the login lookups. Never change it once students
// have activated.

import { HttpError } from './common.js';
import { address } from './admissions_common.js';

const WINDOW_MS = 15 * 60 * 1000;

export const NUMBER_LIMIT = 10; // claim attempts per admission number per window

export const UNLINK_ROLES = ['registrar', 'principal', 'deputyPrincipal'];

export const NO_MATCH = 'These details do not match. Check them or contact the Registrar.';

export const json = (data, status = 200) => new Response(JSON.stringify(data), {
  status,
  headers: { 'Content-Type': 'application/json' },
});

// Capitals, punctuation, extra spaces and word order do not matter (same
// rule as the fees check).
export const words = (text) =>
  String(text ?? '').toLowerCase().normalize('NFKD').replace(/\p{M}/gu, '')
    .split(/[^\p{L}\p{N}]+/u).filter(Boolean).sort().join(' ');

// Same id as AdmissionNumber.bioKey in the app.
export const admissionKey = (number) =>
  number.includes('/') ? number.replaceAll('/', '_') : `N_${number}`;

const windowId = () => Math.floor(Date.now() / WINDOW_MS);

export const counterPath = (key) => `claim_attempts/${key}_${windowId()}`;

export async function hmac(env, purpose, value) {
  if (!env.STUDENT_PIN_KEY) {
    console.error('STUDENT_PIN_KEY is not set.');
    throw new HttpError(503, 'This service is unavailable. Try again.');
  }
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(env.STUDENT_PIN_KEY),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const mac = await crypto.subtle.sign(
    'HMAC', key, new TextEncoder().encode(`${purpose}:${value}`));
  return [...new Uint8Array(mac)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

// Counts the attempt before it is checked, so parallel guesses all count.
export async function countAttempt(env, tools, key, limit) {
  const used = await tools.increment(env, counterPath(key), 'failures', 1);
  if (used > limit) throw new HttpError(429, 'Too many tries. Try again in 15 minutes.');
}

// Guesses at one student's sign-in: [limit] from each caller address, so one
// stranger cannot lock the student out, and five times that from everywhere
// together. A refused address adds nothing to the shared count.
export async function countGuess(env, tools, request, key, limit = NUMBER_LIMIT) {
  await countAttempt(env, tools, `${key}_from_${await address(request)}`, limit);
  await countAttempt(env, tools, key, limit * 5);
}

export async function signedIn(request, env, tools) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  const claims = await tools.verifyIdTokenClaims(header.slice(7), env.FIREBASE_PROJECT_ID);
  if (claims.email_verified === false) throw new HttpError(403, 'Verify your email first.');
  return claims;
}

export async function findStudent(env, tools, number) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'students' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'admissionNumber' }, op: 'EQUAL', value: { stringValue: number },
      },
    },
    limit: 1,
  });
  return rows[0] || null;
}

export const cleanNumber = (value) =>
  typeof value === 'string' ? value.trim().toUpperCase() : '';

export { studentStatus } from './student_status.js';
export { endSession, requireLinkAdmin, unlink } from './student_unlink.js';
