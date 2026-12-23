// The check shared by activation (new sign-in) and linking (an account the
// student already has): admission number, full names and the one-time code must
// all match. Every failure is the same message, and guesses are limited per
// admission number. Returns { key, student, record }.

import { HttpError } from './common.js';
import { sameHash } from './device_common.js';
import { NO_MATCH, NUMBER_LIMIT, cleanNumber, countAttempt, findStudent, admissionKey, words } from './student_account.js';
import { cleanActivationCode, codeHash } from './activation.js';

export async function checkActivation(env, tools, body) {
  const number = cleanNumber(body.admissionNumber);
  if (!number || number.length > 80) throw new HttpError(400, 'Enter your admission number.');
  const key = admissionKey(number);
  await countAttempt(env, tools, `act_${key}`, NUMBER_LIMIT);

  const student = await findStudent(env, tools, number);
  const record = await tools.read(env, `activation_codes/${key}`);
  const given = cleanActivationCode(body.code);
  const givenName = words(body.fullNames);
  // Everything is evaluated before deciding, so timing does not say which part failed.
  const checks = [
    !!student && !student.movedToId,
    givenName.split(' ').length >= 2 && givenName === words(student?.name),
    !!record && !record.used && new Date(record.expiresAt).getTime() > Date.now(),
    !!record && sameHash(await codeHash(env, key, given), record.hash),
  ];
  if (!checks.every(Boolean)) throw new HttpError(403, NO_MATCH);
  return { key, student, record };
}
