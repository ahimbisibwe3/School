// Seals the admission-form details (including the activation code) while the
// link waits to be opened, so a database read alone does not show the code.
// AES-GCM; the key comes from the same server secret as the code hashes.

import { HttpError } from './common.js';

const bytes = (b64) => Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
const text = (u8) => btoa(String.fromCharCode(...u8));

async function key(env) {
  if (!env.STUDENT_PIN_KEY) {
    console.error('STUDENT_PIN_KEY is not set.');
    throw new HttpError(503, 'This service is unavailable. Try again.');
  }
  const digest = await crypto.subtle.digest(
    'SHA-256', new TextEncoder().encode(`admission-form:${env.STUDENT_PIN_KEY}`));
  return crypto.subtle.importKey('raw', digest, 'AES-GCM', false, ['encrypt', 'decrypt']);
}

export async function seal(env, object) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const data = await crypto.subtle.encrypt(
    { name: 'AES-GCM', iv }, await key(env), new TextEncoder().encode(JSON.stringify(object)));
  return `${text(iv)}.${text(new Uint8Array(data))}`;
}

export async function unseal(env, sealed) {
  const [iv, data] = String(sealed).split('.');
  const plain = await crypto.subtle.decrypt(
    { name: 'AES-GCM', iv: bytes(iv) }, await key(env), bytes(data));
  return JSON.parse(new TextDecoder().decode(plain));
}
