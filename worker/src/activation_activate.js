// POST /student/activate  {admissionNumber, fullNames, code, password}
// No sign-in needed: the code is the proof. If number, names and code all
// match, a sign-in is created for the student, tied to the number, and the
// code is used up. The app then signs in with the returned `email`.
//
// Sign-in email: a real one is added later in the profile; until then the
// account uses a hidden address that only this flow knows.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { createUser, deleteUser } from './auth_admin.js';
import { checkActivation } from './activation_check.js';
import { dropLink } from './form_link.js';
import { json } from './student_account.js';
import { cleanEmail } from './student_email.js';

export const MIN_PASSWORD = 8;

export const hiddenEmail = (key) => `${key.toLowerCase()}@students.school.invalid`;

export async function activate(request, env, tools) {
  const body = await jsonBody(request);
  const password = typeof body.password === 'string' ? body.password : '';
  if (password.length < MIN_PASSWORD || password.length > 100) {
    throw new HttpError(400, `Choose a password of at least ${MIN_PASSWORD} characters.`);
  }
  const { key, student, record } = await checkActivation(env, tools, body, request);

  const create = tools.createUser ?? createUser;
  const remove = tools.deleteUser ?? deleteUser;
  // The email the Registrar holds is the sign-in email; a student with none
  // (or one already used by another account) gets a hidden address instead.
  const registrar = cleanEmail((await tools.read(env, `student_contacts/${key}`))?.email);
  let email = hiddenEmail(key);
  let uid = null;
  if (registrar) {
    try {
      uid = await create(env, { email: registrar, password, displayName: student.name });
      email = registrar;
    } catch (_) {
      uid = null;
    }
  }
  uid ??= await create(env, { email, password, displayName: student.name });
  const reserved = await tools.createDocument(env, 'student_link_owners', key, {
    uid, linkedAt: new Date(),
  });
  if (!reserved) {
    await remove(env, uid);
    throw new HttpError(409, 'This student already has an account. Contact the Registrar.');
  }
  await tools.writeDocument(env, `student_links/${uid}`, {
    studentId: student.id, admissionNumber: student.admissionNumber, admissionKey: key,
    loginEmail: email, ...(email === registrar ? { registrarEmail: registrar } : {}),
    linkedAt: new Date(),
  });
  await tools.writeDocument(env, `account_kinds/${uid}`, { kind: 'student' });
  await tools.writeDocument(env, `activation_codes/${key}`, {
    ...record, used: true, usedAt: new Date(),
  });
  await tools.deleteDocument(env, `claim_attempts/act_${key}`);
  await dropLink(env, tools, key); // the code is used: the link has nothing left to show
  return json({ activated: true, email });
}
