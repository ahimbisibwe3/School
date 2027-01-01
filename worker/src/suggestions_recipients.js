// Part of suggestions.js: split out so each file stays short. suggestions.js re-exports it.
import { activeTutor } from './tutor_record.js';
import { HttpError } from './common.js';
import { caller, ID } from './questions.js';
import { ROLES, autoVerifyOn, complainant } from './suggestions_common.js';

// Registrar, Principal, Deputy, and tutors teaching the student's class.
export async function allowedRecipients(env, tools, student) {
  const out = [];
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  for (const s of staff) {
    if (s.status === 'active' && ROLES[s.role]) {
      out.push({ uid: s.id, name: s.name || 'Staff', role: s.role });
    }
  }
  const assignments = await tools.query(env, '', {
    from: [{ collectionId: 'tutor_assignments' }],
  });
  const classOf = new Map();
  const tutors = new Map();
  for (const a of assignments) {
    if (typeof a.subjectId !== 'string' || typeof a.tutorId !== 'string') continue;
    if (!classOf.has(a.subjectId)) {
      const subject = await tools.read(env, `subjects/${a.subjectId}`);
      classOf.set(a.subjectId, subject
        && subject.programType === student.programType && subject.year === student.year);
    }
    if (!classOf.get(a.subjectId) || tutors.has(a.tutorId)) continue;
    const tutor = await activeTutor(env, tools, a.tutorId);
    if (tutor) {
      tutors.set(a.tutorId, true);
      out.push({ uid: a.tutorId, name: tutor.name || 'Tutor', role: 'tutor' });
    }
  }
  return out;
}

export async function suggestionRecipients(request, env, tools) {
  const me = await complainant(request, env, tools);
  const list = await allowedRecipients(env, tools, me.student);
  return Response.json({ recipients: list });
}

// Who may open and answer a suggestion addressed to [toUid] as [toRole]:
// the person themselves, and for the Registrar also an assistant while the
// Registrar's Auto-verify is on.
export async function canHandle(env, tools, uid, suggestion) {
  // A tutor is a staff member holding the tutor role, so a suggestion sent to
  // a tutor is decided by the tutor record before the staff role is compared.
  if (suggestion.toRole === 'tutor') {
    return suggestion.toUid === uid && !!(await activeTutor(env, tools, uid));
  }
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status === 'active') {
    if (suggestion.toRole === 'registrar') {
      if (staff.role === 'registrar') return true;
      return Array.isArray(staff.roles) && staff.roles.includes('registrarAssistant')
        && await autoVerifyOn(env, tools, 'registrar');
    }
    return suggestion.toUid === uid && staff.role === suggestion.toRole;
  }
  return false;
}

export async function handler(request, env, tools, id) {
  const claims = await caller(request, env, tools);
  if (!ID.test(id)) throw new HttpError(404, 'Not found.');
  const s = await tools.read(env, `suggestions/${id}`);
  if (!s || !(await canHandle(env, tools, claims.sub, s))) {
    throw new HttpError(403, 'You do not have access.');
  }
  return { uid: claims.sub, s };
}
