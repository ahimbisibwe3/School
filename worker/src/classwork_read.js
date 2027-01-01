// Part of classwork.js: split out so each file stays short. classwork.js re-exports it.
import { HttpError } from './common.js';
import { json, signedIn } from './student_account.js';
import { guardianStudent, studentLink, studentSession } from './student_session.js';
import { MIN_PUBLIC, performance, summary, where } from './classwork_common.js';

// The signed-in student's classwork: their class only, their own mark only.
export async function mine(request, env, tools) {
  const claims = await signedIn(request, env, tools);
  // A parent or guardian sees what their student sees, read-only.
  let session;
  if (claims.guardianOf) {
    session = await guardianStudent(env, claims, tools.read);
  } else {
    const link = await studentLink(env, claims.sub, tools.read);
    if (!link) throw new HttpError(403, 'Link your admission number first.');
    session = await studentSession(env, claims, link, tools.read);
  }
  const { student, admissionNumber } = session;
  const rows = await tools.query(env, '', where('classwork', 'programType', student.programType));
  return json({
    items: rows
      .filter((i) => Number(i.year) === Number(student.year) &&
        Number(i.semester) === Number(student.semester))
      .sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)))
      .map((i) => ({
        ...summary(i),
        tutorName: i.tutorName,
        mark: i.published ? (i.marks?.[admissionNumber] ?? null) : null,
        performance: i.published && i.share ? performance(i) : null,
      })),
  });
}

export async function publicList(env, tools) {
  const rows = await tools.query(env, '', where('classwork', 'share', 'everyone'));
  return json({
    items: rows
      .filter((i) => i.published && Object.keys(i.marks || {}).length >= MIN_PUBLIC)
      .map((i) => ({ ...summary(i), performance: performance(i) })),
  });
}
