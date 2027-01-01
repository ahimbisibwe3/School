// Who may use a subject's files.

import { holdsTutorRole } from './tutor_record.js';
import { HttpError } from './common.js';
import { getDoc, findSubject } from './documents.js';
import { STUDYING, studentLink, studentSession } from './student_session.js';
import { verifyIdTokenClaims } from './token.js';

// ---------------------------------------------------------------- Access

/// Returns who the caller is, or throws. `admin` may act on any file.
export async function authorize(request, env, subjectId) {
  const denied = new HttpError(403, 'You do not have access to this file.');
  const auth = request.headers.get('Authorization') || '';

  if (auth.startsWith('Bearer ')) {
    const token = auth.slice(7);
    const claims = await verifyIdTokenClaims(token, env.FIREBASE_PROJECT_ID);
    const uid = claims.sub;

    // A linked account is a student account. It never goes through the staff
    // and tutor checks below, which read staff and tutor records the rules do
    // not let a student open.
    const link = await studentLink(env, uid);
    if (link) {
      // Students may only read.
      if (request.method !== 'GET') throw denied;
      const { student } = await studentSession(env, claims, link);
      if (!STUDYING.includes(student.status)) throw denied;
      const subject = await findSubject(env, subjectId);
      if (!subject?.programType || subject.programType !== student.programType) throw denied;
      return { uid, student: true };
    }

    const staff = await getDoc(env, `staff/${uid}`, token);
    if (staff?.status === 'active') {
      // The Registrar owns academics, so only the Registrar changes files.
      if (staff.role === 'registrar') return { uid, admin: true };
      // The Principal and Deputy Principal view; they never upload or delete.
      if (['principal', 'deputyPrincipal'].includes(staff.role)) {
        if (request.method !== 'GET') throw denied;
        return { uid, admin: true };
      }
    }
    // A staff member holding the tutor role.
    const tutor = holdsTutorRole(staff) ? staff : null;
    if (tutor?.status === 'active') {
      const assigned = await getDoc(env, `tutor_assignments/${uid}_${subjectId}`, token);
      if (assigned) return { uid, admin: false };
    }
    throw denied;
  }

  throw new HttpError(401, 'Sign in to use files.');
}
