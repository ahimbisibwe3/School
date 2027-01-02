// Sign-in by username or admission number.
//
//   POST /student/login/resolve  {identifier, password}  -> {email}
//     The app signs in with Firebase using this email and the password. The
//     account's email is given only when the password is right for it.
//     Otherwise an email goes back unchanged and a name gets a made-up
//     address, so the answer never says whether a student exists.
//   POST /student/username  {username}  signed in: set or change the username
//
// Collection (this Worker only):
//   student_usernames/{name}  admissionKey, uid

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { verifyPassword } from './auth_admin.js';
import { address } from './admissions_common.js';
import { NUMBER_LIMIT, cleanNumber, countAttempt, countGuess, hmac, json, signedIn, admissionKey } from './student_account.js';
import { aliasId, cleanEmail } from './student_email.js';

export const USERNAME = /^[a-z0-9.]{4,20}$/;

// Lookups per caller address per 15 minutes; a school shares one address.
export const ADDRESS_LOOKUP_LIMIT = 100;

export const USERNAME_GAP_MS = 30 * 24 * 60 * 60 * 1000;

async function accountEmail(env, tools, key) {
  const owner = await tools.read(env, `student_link_owners/${key}`);
  const link = owner?.uid ? await tools.read(env, `student_links/${owner.uid}`) : null;
  return link?.loginEmail ?? null;
}

export async function resolveLogin(request, env, tools) {
  const body = await jsonBody(request);
  const raw = typeof body.identifier === 'string' ? body.identifier.trim() : '';
  if (!raw || raw.length > 120) throw new HttpError(400, 'Enter your username, email or admission number.');
  const password = typeof body.password === 'string' && body.password.length <= 200
    ? body.password : '';
  await countAttempt(env, tools, `login_ip_${await address(request)}`, ADDRESS_LOOKUP_LIMIT);
  const name = raw.toLowerCase();
  await countGuess(env, tools, request, `login_${await hmac(env, 'login', name)}`, NUMBER_LIMIT * 3);
  const passwordOk = async (email) => !!password &&
    (tools.verifyPassword ?? verifyPassword)(env, email, password);

  if (raw.includes('@')) {
    // An extra email a student added signs in to their account; any other
    // email is what Firebase already knows.
    const alias = cleanEmail(raw) ? await tools.read(env, `student_email_aliases/${await aliasId(env, cleanEmail(raw))}`) : null;
    const viaAlias = alias?.admissionKey ? await accountEmail(env, tools, alias.admissionKey) : null;
    return json({ email: viaAlias && await passwordOk(viaAlias) ? viaAlias : raw });
  }

  const byName = USERNAME.test(name) ? await tools.read(env, `student_usernames/${name}`) : null;
  const key = byName?.admissionKey ?? admissionKey(cleanNumber(raw));
  const email = await accountEmail(env, tools, key);
  const fake = `${(await hmac(env, 'unknown-login', name)).slice(0, 20)}@students.school.invalid`;
  // Tried for unknown names too, so the time taken does not tell them apart.
  const ok = await passwordOk(email ?? fake);
  return json({ email: email && ok ? email : fake });
}

export async function setUsername(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const link = await tools.read(env, `student_links/${sub}`);
  if (!link) throw new HttpError(403, 'Only a student account can set a username.');
  const name = String((await jsonBody(request)).username ?? '').trim().toLowerCase();
  if (!USERNAME.test(name)) {
    throw new HttpError(400, 'Use 4 to 20 letters, numbers or dots.');
  }
  if (name === link.username) return json({ username: name });
  const last = link.usernameChangedAt ? new Date(link.usernameChangedAt).getTime() : 0;
  if (Date.now() - last < USERNAME_GAP_MS) {
    throw new HttpError(429, 'You can change your username once every 30 days.');
  }
  const taken = await tools.createDocument(env, 'student_usernames', name, {
    admissionKey: link.admissionKey, uid: sub,
  });
  if (!taken) throw new HttpError(409, 'That username is taken. Try another.');
  if (link.username) await tools.deleteDocument(env, `student_usernames/${link.username}`);
  await tools.writeDocument(env, `student_links/${sub}`, {
    ...link, username: name, usernameChangedAt: new Date(),
  });
  return json({ username: name });
}
