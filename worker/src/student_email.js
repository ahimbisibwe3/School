// A student's emails.
//
// The email the Registrar holds is the student's sign-in email (it becomes the
// account's email at activation) and only the Registrar changes it. A student
// may add ONE other email, which signs in to the same account but never
// replaces the Registrar's.
//
//   GET  /student/emails         signed in -> {registrarEmail, aliasEmail,
//        username, phone}: the student's login details (never a password or code)
//   POST /student/email/add      signed in {email}
//   POST /student/email/remove   signed in
//   POST /student/email/sync     Registrar level {admissionNumber}: after the
//        Registrar corrected the email on the record, the account follows it
//
// Collection (this Worker only):
//   student_email_aliases/{keyed hash of the email}  admissionKey, uid

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { json, admissionKey, cleanNumber } from './student_account.js';
import { requireLinkAdmin } from './student_unlink.js';
import { setEmail } from './auth_admin.js';
import { aliasId, cleanEmail } from './student_email_common.js';
export { HIDDEN_DOMAIN, cleanEmail, aliasId, ownEmails } from './student_email_common.js';
export { addEmail, removeEmail } from './student_email_write.js';

export async function syncRegistrarEmail(request, env, tools) {
  const admin = await requireLinkAdmin(request, env, tools);
  const number = cleanNumber((await jsonBody(request)).admissionNumber);
  if (!number) throw new HttpError(400, 'Enter the admission number.');
  const key = admissionKey(number);
  const owner = await tools.read(env, `student_link_owners/${key}`);
  const link = owner?.uid ? await tools.read(env, `student_links/${owner.uid}`) : null;
  if (!link) throw new HttpError(404, 'That student has no account.');
  const email = cleanEmail((await tools.read(env, `student_contacts/${key}`))?.email);
  if (!email) throw new HttpError(400, 'No valid email is on the student\u2019s record.');
  if (email === link.loginEmail) return json({ email, changed: false });
  try {
    await (tools.setEmail ?? setEmail)(env, owner.uid, email);
  } catch (e) {
    if (e instanceof HttpError) {
      throw new HttpError(409, 'That email is already used by another account.');
    }
    throw e;
  }
  // The alias must not duplicate the new sign-in email.
  const aliasGone = link.aliasEmail === email;
  if (aliasGone) await tools.deleteDocument(env, `student_email_aliases/${await aliasId(env, email)}`);
  const { aliasEmail: _a, ...rest } = link;
  await tools.writeDocument(env, `student_links/${owner.uid}`, {
    ...(aliasGone ? rest : link), loginEmail: email, registrarEmail: email,
  });
  console.log(`sign-in email synced for ${key} by ${admin}`);
  return json({ email, changed: true });
}
