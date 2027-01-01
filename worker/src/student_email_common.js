// Part of student_email.js: split out so each file stays short. student_email.js re-exports it.
import { HttpError } from './common.js';
import { hmac, json, signedIn, admissionKey } from './student_account.js';

export const HIDDEN_DOMAIN = '@students.school.invalid';

const EMAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,}$/;

export const cleanEmail = (value) => {
  const e = typeof value === 'string' ? value.trim().toLowerCase() : '';
  return EMAIL.test(e) && e.length <= 254 && !e.endsWith(HIDDEN_DOMAIN) ? e : '';
};

export const aliasId = (env, email) => hmac(env, 'email-alias', email);

export async function myLink(request, env, tools) {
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
