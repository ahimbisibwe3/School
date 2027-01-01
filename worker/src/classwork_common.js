// Part of classwork.js: split out so each file stays short. classwork.js re-exports it.
import { activeTutor } from './tutor_record.js';
import { HttpError } from './common.js';
import { json, signedIn } from './student_account.js';
import { STUDYING } from './student_session.js';

// Smaller groups are never shown to the public.
export const MIN_PUBLIC = 10;

const VIEWERS = ['registrar', 'principal', 'deputyPrincipal'];

// Percentages only. Half the total or more is a pass.
export function performance(item) {
  const marks = Object.values(item.marks || {});
  if (!marks.length) return null;
  const passed = Math.round(
    (marks.filter((m) => m * 2 >= item.outOf).length * 100) / marks.length);
  return { passed, failed: 100 - passed };
}

export const summary = (item) => ({
  id: item.id, title: item.title, subjectName: item.subjectName,
  programType: item.programType, year: item.year, semester: item.semester,
  outOf: item.outOf, published: item.published, share: item.share,
});

export const where = (collectionId, field, value) => ({
  from: [{ collectionId }],
  where: { fieldFilter: { field: { fieldPath: field }, op: 'EQUAL', value: { stringValue: value } } },
});

async function roster(env, tools, subject) {
  const rows = await tools.query(env, '', where('students', 'programType', subject.programType));
  return rows
    .filter((s) => Number(s.year) === Number(subject.year) &&
      Number(s.semester) === Number(subject.semester) && STUDYING.includes(s.status || 'active'))
    .map((s) => ({ number: s.admissionNumber, name: s.name }))
    .sort((a, b) => a.name.localeCompare(b.name));
}

// The tutor assigned to the subject, or null.
export async function assignedTutor(env, tools, uid, subjectId) {
  const tutor = await activeTutor(env, tools, uid);
  if (!tutor) return null;
  return (await tools.read(env, `tutor_assignments/${uid}_${subjectId}`)) ? tutor : null;
}

export async function notify(env, tools, item, kind, title, body) {
  const key = `p_${item.programType}_y_${item.year}`;
  const id = `cw_${item.id}_${kind}`;
  const created = await tools.createDocument(env, 'student_notices', id, {
    title, body, audience: [key], fromUid: item.tutorId,
    fromName: item.tutorName, createdAt: new Date(),
  });
  if (!created) return true;
  try {
    const result = await tools.sendPush(env, { topic: `school_${key}` },
      { id, title, body, sensitive: false, fromName: item.tutorName });
    return !!result.sent;
  } catch (error) {
    console.error('Classwork push failed', error.message);
    return false;
  }
}

export async function subjectWork(request, env, tools, subjectId) {
  const { sub } = await signedIn(request, env, tools);
  const tutor = await assignedTutor(env, tools, sub, subjectId);
  if (!tutor) {
    const staff = await tools.read(env, `staff/${sub}`);
    if (staff?.status !== 'active' || !VIEWERS.includes(staff.role)) {
      throw new HttpError(403, 'You do not have access.');
    }
  }
  const subject = await tools.read(env, `subjects/${subjectId}`);
  if (!subject) throw new HttpError(404, 'That subject no longer exists.');
  const items = await tools.query(env, '', where('classwork', 'subjectId', subjectId));
  return json({
    canEdit: !!tutor,
    students: await roster(env, tools, subject),
    // A tutor sees only their own work; the office sees all of it.
    items: items.filter((i) => !tutor || i.tutorId === sub)
      .sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)))
      .map((i) => ({ ...summary(i), marks: i.marks || {}, performance: performance(i) })),
  });
}
