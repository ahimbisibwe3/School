// Part of device_common.js: split out so each file stays short. device_common.js re-exports it.
import { HttpError } from './common.js';

// No 0/O or 1/I. 32 letters, so a random byte maps evenly onto it.
const CODE_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

const CODE_LENGTH = 12;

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
