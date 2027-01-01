// A signed-in student for the Worker's file, UHPAB and fee paths.
//
// The student signs in with Google or email, so the caller is known by token.
// The admission number comes from the link the Worker wrote when the student
// claimed it (student_links/{uid}), never from the request. Access also needs
// nothing more: there is no PIN, and a Registrar reset or block deletes the
// link (and with it a guardian's session, which is keyed to the owner record).
//
// Everything here is read with the service account. The rules keep
// student_links closed to apps, so a read made with the student's own token
// would be refused.

import { HttpError } from './common.js';
import { read } from './service_account.js';
import { verifyIdTokenClaims } from './token.js';

// Studying now: active, retake or pushed back.
export const STUDYING = ['active', 'retake', 'pushedBack'];

export const BLOCKED = 'Account blocked. Contact administration.';

// A terminated course: still marked so, or archived without being moved to a
// new number. Such a student (and their guardians) has no access at all.
export const isTerminated = (student) =>
  student?.status === 'courseTerminated' ||
  (student?.status === 'archived' && !student?.movedTo && !student?.movedToId);

// The link of a student account, or null when this account has none. A linked
// account is a student account only: callers never send it into the staff or
// tutor checks.
export async function studentLink(env, uid, readDoc = read) {
  return readDoc(env, `student_links/${uid}`);
}

// Returns the student the link points to:
// { uid, admissionNumber, admissionKey, student }.
export async function studentSession(env, claims, link, readDoc = read) {
  if (claims.email_verified === false) throw new HttpError(403, 'Verify your email first.');
  const student = typeof link?.studentId === 'string' && link.studentId
    ? await readDoc(env, `students/${link.studentId}`)
    : null;
  if (!student || typeof link.admissionNumber !== 'string' || typeof link.admissionKey !== 'string') {
    throw new HttpError(403, 'You do not have access.');
  }
  if (isTerminated(student)) throw new HttpError(403, BLOCKED);
  return {
    uid: claims.sub,
    admissionNumber: link.admissionNumber,
    admissionKey: link.admissionKey,
    student,
  };
}

// A guardian session (custom token with `guardianOf`/`guardianOfId`): the same
// student, read-only. It lasts only while the student's account is live.
export async function guardianStudent(env, claims, readDoc = read) {
  const key = claims.guardianOf;
  const owner = typeof key === 'string' && key
    ? await readDoc(env, `student_link_owners/${key}`) : null;
  const student = owner && typeof claims.guardianOfId === 'string' && claims.guardianOfId
    ? await readDoc(env, `students/${claims.guardianOfId}`) : null;
  if (!student || typeof student.admissionNumber !== 'string') {
    throw new HttpError(403, 'You do not have access.');
  }
  if (isTerminated(student)) throw new HttpError(403, BLOCKED);
  return {
    uid: claims.sub, admissionNumber: student.admissionNumber, admissionKey: key,
    student, guardian: true,
  };
}

// The student behind a Bearer token, for the paths that read a student's own
// records (UHPAB results, fees, circular): the student's account or that
// student's guardian. No link means no access. Throws `denied` as a 403.
export async function accountStudent(env, token, denied) {
  const claims = await verifyIdTokenClaims(token, env.FIREBASE_PROJECT_ID);
  if (claims.guardianOf) return guardianStudent(env, claims);
  const link = await studentLink(env, claims.sub);
  if (!link) throw new HttpError(403, denied);
  return studentSession(env, claims, link);
}
