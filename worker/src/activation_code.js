// Part of activation.js: split out so each file stays short. activation.js re-exports it.
import { HttpError } from './common.js';
import { hmac } from './student_account.js';

export const CODE_MS = 24 * 60 * 60 * 1000;

// No 0/O or 1/I. 32 letters, so a random byte maps evenly onto it.
const ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

export const newActivationCode = () =>
  [...crypto.getRandomValues(new Uint8Array(8))]
    .map((b) => ALPHABET[b % ALPHABET.length]).join('');

export const cleanActivationCode = (value) =>
  typeof value === 'string' ? value.replace(/[\s-]/g, '').toUpperCase() : '';

export const codeHash = (env, key, code) => hmac(env, `activation:${key}`, code);

/**
 * A new student's first link needs a passed interview: either the one on the
 * application they were admitted from, or the one the Registrar recorded on
 * their record. Students past Year 1 Semester 1, and records with no intake
 * (older ones), are not asked; neither is anyone who already has an account.
 */

export async function requireInterview(env, tools, student, number, key) {
  if (student.year !== 1 || student.semester !== 1 || !student.intake) return;
  const recorded = await tools.read(env, `student_interviews/${key}`);
  if (recorded?.result === 'passed') return;
  const applications = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: { fieldFilter: { field: { fieldPath: 'admittedNumber' }, op: 'EQUAL', value: { stringValue: number } } },
    limit: 1,
  });
  if (applications[0]?.interview?.result === 'passed') return;
  throw new HttpError(409, 'Record a passed interview and score for this student before sending the link.');
}
