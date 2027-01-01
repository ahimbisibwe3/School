// A parent or guardian signs in with the student's admission number, the
// student's full names and the student's password. The student gives them
// these (and a new password if they change it).
//
//   POST /student/guardian/session  {admissionNumber, fullNames, password}
//        -> {token}   a Firebase custom token for a READ-ONLY session
//
// The session carries `guardianOf` (student key) and `guardianOfId` (students
// record id). The rules and the Worker let it read what the student reads and
// never write, and both stop at once when the student's account is reset or
// blocked. Every failure gives the same message.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { NO_MATCH, NUMBER_LIMIT, cleanNumber, countAttempt, findStudent, json, admissionKey, words } from './student_account.js';
import { createCustomToken } from './custom_token.js';
import { verifyPassword } from './auth_admin.js';
import { BLOCKED, isTerminated } from './student_session.js';

export async function guardianSession(request, env, tools) {
  const body = await jsonBody(request);
  const number = cleanNumber(body.admissionNumber);
  if (!number || number.length > 80) throw new HttpError(400, 'Enter the admission number.');
  const password = typeof body.password === 'string' ? body.password : '';
  if (!password || password.length > 100) throw new HttpError(400, 'Enter the student\u2019s password.');
  const key = admissionKey(number);
  await countAttempt(env, tools, `guard_${key}`, NUMBER_LIMIT);

  const student = await findStudent(env, tools, number);
  const owner = await tools.read(env, `student_link_owners/${key}`);
  const link = owner?.uid ? await tools.read(env, `student_links/${owner.uid}`) : null;
  const givenName = words(body.fullNames);
  const namesOk = !!student && !student.movedToId &&
    givenName.split(' ').length >= 2 && givenName === words(student.name);
  // The password is only tried when everything before it matched, and a miss
  // looks the same as any other.
  const passwordOk = namesOk && !!link?.loginEmail &&
    await (tools.verifyPassword ?? verifyPassword)(env, link.loginEmail, password);
  if (!namesOk || !passwordOk) throw new HttpError(403, NO_MATCH);
  // Only said once the names and password are right, so it tells a stranger nothing.
  if (isTerminated(student)) throw new HttpError(403, BLOCKED);

  await tools.deleteDocument(env, `claim_attempts/guard_${key}`);
  // The parent's name, if the Registrar or Bursar saved one (shown in the greeting).
  const saved = (await tools.read(env, `student_contacts/${key}`))?.guardianName;
  const guardianName = typeof saved === 'string' ? saved.trim().slice(0, 80) : '';
  const token = await (tools.customToken ?? createCustomToken)(env, `g_${key}`, {
    guardianOf: key, guardianOfId: student.id, ...(guardianName ? { guardianName } : {}),
  });
  return json({ token });
}
