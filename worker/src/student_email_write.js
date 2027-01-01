// Part of student_email.js: split out so each file stays short. student_email.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { json, admissionKey } from './student_account.js';
import { aliasId, cleanEmail, myLink } from './student_email_common.js';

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
