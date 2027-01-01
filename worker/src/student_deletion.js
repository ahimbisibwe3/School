// A student deleting their own app account.
//
// POST /student/delete-request (signed in, password or Google entered in the
// last five minutes) gives the account an erase date 30 days on. Until then
// the account works as usual and the student can change their mind:
// POST /student/delete-cancel. The daily job in student_deletion_job.js then
// erases the login and what the student added themselves.
//
// Collection (this Worker only): student_deletions/{uid}  requestedAt, dueAt.
// A record of its own, so the link's other rewrites cannot alter the date.
//
// The student's school records (results, fees, attendance, discipline, the
// contacts the Registrar holds) are the school's and are not touched; a
// student who has left asks the Registrar to erase those. The Registrar can
// issue a new activation code if the student wants an account again.
//
// A parent or guardian session has no student link, so it is refused.

import { HttpError } from './common.js';
import { json, signedIn } from './student_account.js';

export const DELETION_DAYS = 30;
const REAUTH_SECONDS = 300;
const DAY_MS = 24 * 60 * 60 * 1000;

async function ownLink(request, env, tools) {
  const claims = await signedIn(request, env, tools);
  const link = await tools.read(env, `student_links/${claims.sub}`);
  if (!link) throw new HttpError(403, 'Only a student account can do this.');
  return { claims, link };
}

export async function requestStudentDeletion(request, env, tools) {
  const { claims } = await ownLink(request, env, tools);
  const authTime = Number(claims.auth_time) || 0;
  if (Math.floor(Date.now() / 1000) - authTime > REAUTH_SECONDS) {
    throw new HttpError(403, 'Enter your password again to delete your account.');
  }
  const now = new Date();
  const dueAt = new Date(now.getTime() + DELETION_DAYS * DAY_MS);
  await tools.writeDocument(env, `student_deletions/${claims.sub}`, {
    requestedAt: now,
    dueAt,
  });
  return json({ dueAt: dueAt.toISOString() });
}

export async function cancelStudentDeletion(request, env, tools) {
  const { claims } = await ownLink(request, env, tools);
  await tools.deleteDocument(env, `student_deletions/${claims.sub}`);
  return json({ cancelled: true });
}
