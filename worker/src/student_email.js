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
import { hmac, json, signedIn, admissionKey, cleanNumber } from './student_account.js';
import { requireLinkAdmin } from './student_unlink.js';
import { setEmail } from './auth_admin.js';

export const HIDDEN_DOMAIN = '@students.school.invalid';

const EMAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,}$/;

export const cleanEmail = (value) => {
  const e = typeof value === 'string' ? value.trim().toLowerCase() : '';
  return EMAIL.test(e) && e.length <= 254 && !e.endsWith(HIDDEN_DOMAIN) ? e : '';
};

export const aliasId = (env, email) => hmac(env, 'email-alias', email);

async function myLink(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const link = await tools.read(env, `student_links/${sub}`);
  if (!link) throw new HttpError(403, 'Only a student account has emails.');
  return { sub, link };
}

export async function ownEmails(request, env, tools) {
  const { link } = await myLink(request, env, tools);
  const contact = (await tools.read(env, `student_contacts/${link.admissionKey}`)) ?? {};
  return json({
    registrarEmail: link.registrarEmail ?? '', aliasEmail: link.aliasEmail ?? '',
    username: link.username ?? '', phone: contact.phone ?? '',
  });
}

export async function addEmail(request, env, tools) {
  const { sub, link } = await myLink(request, env, tools);
  const email = cleanEmail((await jsonBody(request)).email);
  if (!email) throw new HttpError(400, 'Enter a valid email address.');
  if (email === link.registrarEmail || email === link.loginEmail) {
    throw new HttpError(400, 'That is already your email on file.');
  }
  // Not an email another student's record holds.
  const held = await tools.query(env, '', {
    from: [{ collectionId: 'student_contacts' }],
    where: { fieldFilter: { field: { fieldPath: 'email' }, op: 'EQUAL', value: { stringValue: email } } },
    limit: 1,
  });
  if (held.length && held[0].id !== link.admissionKey) {
    throw new HttpError(409, 'That email belongs to another student. Use a different one.');
  }
  const id = await aliasId(env, email);
  const taken = await tools.createDocument(env, 'student_email_aliases', id, {
    admissionKey: link.admissionKey, uid: sub,
  });
  if (!taken) throw new HttpError(409, 'That email is already in use. Use a different one.');
  if (link.aliasEmail) {
    await tools.deleteDocument(env, `student_email_aliases/${await aliasId(env, link.aliasEmail)}`);
  }
  await tools.writeDocument(env, `student_links/${sub}`, { ...link, aliasEmail: email });
  return json({ aliasEmail: email });
}

export async function removeEmail(request, env, tools) {
  const { sub, link } = await myLink(request, env, tools);
  if (link.aliasEmail) {
    await tools.deleteDocument(env, `student_email_aliases/${await aliasId(env, link.aliasEmail)}`);
    const { aliasEmail: _gone, ...rest } = link;
    await tools.writeDocument(env, `student_links/${sub}`, rest);
  }
  return json({ aliasEmail: '' });
}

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
