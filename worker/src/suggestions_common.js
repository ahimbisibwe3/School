// Part of suggestions.js: split out so each file stays short. suggestions.js re-exports it.
import { HttpError } from './common.js';
import { STUDYING, guardianStudent, studentLink, studentSession } from './student_session.js';
import { caller, ID } from './questions.js';

export const DAILY_SUGGESTIONS = 3;

export const DAILY_FOLLOW_UPS = 10;

export const MAX_SUBJECT = 100;

export const MAX_BODY = 2000;

export const ROLES = { registrar: 'registrar', principal: 'principal', deputyPrincipal: 'deputyPrincipal' };

export const clean = (v, max) => (typeof v === 'string' ? v.trim() : '').slice(0, max + 1);

export const iso = (v) => (v instanceof Date ? v.toISOString() : v ?? null);

export async function autoVerifyOn(env, tools, senior) {
  const switches = await tools.read(env, 'settings/autoVerify');
  return (switches?.[senior] ?? true) === true;
}

// The student or guardian writing. Never trusts the request for who.
export async function complainant(request, env, tools) {
  const claims = await caller(request, env, tools);
  const link = await studentLink(env, claims.sub, tools.read);
  let session;
  let kind;
  if (link) {
    session = await studentSession(env, claims, link, tools.read);
    kind = 'student';
  } else if (claims.guardianOf) {
    session = await guardianStudent(env, claims, tools.read);
    kind = 'guardian';
  } else {
    throw new HttpError(403, 'Only students and their parents can use the suggestion box.');
  }
  if (!STUDYING.includes(session.student.status)) {
    throw new HttpError(403, 'You do not have access.');
  }
  const name = session.student.name || 'Student';
  return {
    uid: claims.sub,
    kind,
    student: session.student,
    admissionKey: session.admissionKey,
    fromName: kind === 'guardian' ? `Parent of ${name}` : name,
  };
}

export async function people(env, tools, suggestion) {
  if (suggestion.toRole !== 'registrar') return [{ id: suggestion.toUid }];
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  const assisted = await autoVerifyOn(env, tools, 'registrar');
  return staff.filter((s) => s.status === 'active' && (s.role === 'registrar' ||
    (assisted && Array.isArray(s.roles) && s.roles.includes('registrarAssistant'))));
}

export async function repliesOf(env, tools, id) {
  const rows = await tools.query(env, `/suggestions/${id}`, {
    from: [{ collectionId: 'replies' }],
  });
  return rows
    .map((r) => ({ id: r.id, fromKind: r.fromKind, fromName: r.fromName, body: r.body,
      createdAt: r.createdAt }))
    .sort((a, b) => String(a.createdAt).localeCompare(String(b.createdAt)));
}

export async function own(env, tools, me, id) {
  if (!ID.test(id)) throw new HttpError(404, 'Not found.');
  const s = await tools.read(env, `suggestions/${id}`);
  if (!s || s.fromUid !== me.uid) throw new HttpError(404, 'Not found.');
  return s;
}
