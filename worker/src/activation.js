// Activation codes: the one-time code on a student's admission form.
//
//   POST /student/activation/issue  {admissionNumber, reset?}
//        Registrar, Principal, Deputy -> {code, expiresAt}. Shown once.
//        `reset` first cuts off the student's current account (lost device,
//        forgotten password, unauthorised access), then issues a new code.
//   POST /student/activation/block  {admissionNumber}   same people: cuts the
//        account off and issues no code.
//
// Collection (this Worker only):
//   activation_codes/{admissionKey}  hash, expiresAt, used, issuedBy
// The code is stored hashed, lasts 24 hours and works once.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { cleanNumber, findStudent, hmac, json, admissionKey } from './student_account.js';
import { requireLinkAdmin } from './student_unlink.js';
import { cutOff } from './activation_cut_off.js';
import { createFormLink } from './form_link.js';

export const CODE_MS = 24 * 60 * 60 * 1000;

// No 0/O or 1/I. 32 letters, so a random byte maps evenly onto it.
const ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

export const newActivationCode = () =>
  [...crypto.getRandomValues(new Uint8Array(8))]
    .map((b) => ALPHABET[b % ALPHABET.length]).join('');

export const cleanActivationCode = (value) =>
  typeof value === 'string' ? value.replace(/[\s-]/g, '').toUpperCase() : '';

export const codeHash = (env, key, code) => hmac(env, `activation:${key}`, code);

export async function issueActivation(request, env, tools) {
  const admin = await requireLinkAdmin(request, env, tools);
  const body = await jsonBody(request);
  const number = cleanNumber(body.admissionNumber);
  if (!number) throw new HttpError(400, 'Enter the admission number.');
  const student = await findStudent(env, tools, number);
  if (!student || student.movedToId) throw new HttpError(404, 'No such student.');
  const key = admissionKey(number);

  const owner = await tools.read(env, `student_link_owners/${key}`);
  if (owner && body.reset !== true) {
    throw new HttpError(409, 'This student already has an account. Use reset to issue a new code.');
  }
  if (owner) await cutOff(env, tools, key, admin);

  const code = newActivationCode();
  const expiresAt = new Date(Date.now() + CODE_MS);
  await tools.writeDocument(env, `activation_codes/${key}`, {
    hash: await codeHash(env, key, code),
    expiresAt, used: false, issuedBy: admin, issuedAt: new Date(),
  });
  console.log(`activation code issued for ${key} by ${admin}`);

  // The link the Registrar sends: the form with this code, opened once.
  const contact = (await tools.read(env, `student_contacts/${key}`)) ?? {};
  const link = await createFormLink(env, tools, {
    key, expiresAt, origin: new URL(request.url).origin,
    details: {
      name: student.name, admissionNumber: student.admissionNumber, code,
      email: contact.email ?? '', phone: contact.phone ?? '',
    },
  });
  return json({ code, expiresAt: expiresAt.toISOString(), link, phone: contact.phone ?? '' });
}

export async function blockAccount(request, env, tools) {
  const admin = await requireLinkAdmin(request, env, tools);
  const number = cleanNumber((await jsonBody(request)).admissionNumber);
  if (!number) throw new HttpError(400, 'Enter the admission number.');
  const key = admissionKey(number);
  if (!(await tools.read(env, `student_link_owners/${key}`))) {
    throw new HttpError(404, 'That student has no account.');
  }
  await cutOff(env, tools, key, admin);
  return json({ blocked: true });
}
