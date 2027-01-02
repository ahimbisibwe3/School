// POST /student/link  {admissionNumber, fullNames, code}   signed in
// For a student who signed in first (Google, or an email) and now proves who
// they are: the same number + names + code as activation, but the account that
// is already signed in becomes the student's. No password is created here, so a
// guardian can sign in only after the student has a password on the account.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { json, signedIn } from './student_account.js';
import { checkActivation } from './activation_check.js';
import { dropLink } from './form_link.js';

export async function linkAccount(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  if (await tools.read(env, `student_links/${sub}`)) {
    throw new HttpError(409, 'This account is already linked to a student.');
  }
  const { key, student, record } = await checkActivation(env, tools, await jsonBody(request), request);
  const reserved = await tools.createDocument(env, 'student_link_owners', key, {
    uid: sub, linkedAt: new Date(),
  });
  if (!reserved) throw new HttpError(409, 'This student already has an account. Contact the Registrar.');
  // A request left from an earlier link must not erase this one.
  await tools.deleteDocument(env, `student_deletions/${sub}`);
  await tools.writeDocument(env, `student_links/${sub}`, {
    studentId: student.id, admissionNumber: student.admissionNumber, admissionKey: key,
    linkedAt: new Date(),
  });
  await tools.writeDocument(env, `account_kinds/${sub}`, { kind: 'student' });
  await tools.writeDocument(env, `activation_codes/${key}`, {
    ...record, used: true, usedAt: new Date(),
  });
  await tools.deleteDocument(env, `claim_attempts/act_${key}`);
  await dropLink(env, tools, key); // the code is used: the link has nothing left to show
  return json({ linked: true });
}
