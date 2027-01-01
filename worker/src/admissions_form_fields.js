// Part of admissions_form.js: split out so each file stays short. admissions_form.js re-exports it.
import { HttpError } from './common.js';

const MIN_AGE = 15;

const MAX_AGE = 70;

// UNEB letters (lower secondary A-E, UACE A-F and O) and the older D1-F9.
export const GRADE = /^([A-FO]|D[12]|C[3-6]|P[78]|F9)$/;

export const bad = (message) => { throw new HttpError(400, message); };

export function text(value, label, min, max) {
  const clean = typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : '';
  if (clean.length < min || clean.length > max || /[\u0000-\u001f]/.test(clean)) {
    bad(`Check the ${label}.`);
  }
  return clean;
}

// Ugandan numbers as 07XXXXXXXX or +256XXXXXXXXX, or another country's with
// its + code (a sponsor may live abroad). Stored with the + code.
export function phone(value, label = 'phone number') {
  const clean = typeof value === 'string' ? value.replace(/[\s()-]/g, '') : '';
  if (/^0[0-9]{9}$/.test(clean)) return `+256${clean.slice(1)}`;
  if (/^\+256[0-9]{9}$/.test(clean)) return clean;
  if (/^\+(?!256)[1-9][0-9]{7,14}$/.test(clean)) return clean;
  return bad(`Check the ${label}.`);
}

export function dateOfBirth(value, now) {
  const match = typeof value === 'string' && /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  const date = match && new Date(`${value}T00:00:00Z`);
  // Rejects dates that do not exist, such as 30 February.
  if (!date || Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    bad('Choose your date of birth.');
  }
  const birthdayPassed = now.toISOString().slice(5, 10) >= value.slice(5);
  const age = now.getUTCFullYear() - date.getUTCFullYear() - (birthdayPassed ? 0 : 1);
  if (age < MIN_AGE || age > MAX_AGE) bad('Check your date of birth.');
  return value;
}
