// Part of staff_notices.js: split out so each file stays short. staff_notices.js re-exports it.
import { HttpError } from './common.js';
import { signedIn } from './student_account.js';
import { studentLink, studentSession } from './student_session.js';
import { download } from './file_store.js';
import { studentAudiences } from './student_notice_audience.js';
import { canReachStudents, customStaff, json } from './staff_notices_common.js';

// A student opens the file of a notice that was sent to them, and no other.
export async function studentNoticeFile(request, env, tools, id) {
  const claims = await signedIn(request, env, tools);
  const link = await studentLink(env, claims.sub, tools.read);
  if (!link) throw new HttpError(403, 'Link your admission number first.');
  const { student } = await studentSession(env, claims, link, tools.read);
  const notice = await tools.read(env, `student_notices/${id}`);
  const mine = studentAudiences(student, link.studentId);
  if (!notice?.file || !notice.audience?.some((key) => mine.has(key))) {
    throw new HttpError(404, 'File not found.');
  }
  return download(env, { key: notice.file.key, name: notice.file.name });
}

// What was sent to one student (their own, class and set), for the Documents
// tab. Senders only; the Principal's access is unchanged.
export async function studentDocuments(request, env, tools, studentId) {
  const { staff } = await customStaff(request, env, tools);
  // What was sent to one student is for the Registrar and the Bursar. Custom
  // staff reach a class or a set only, never a person's documents.
  if (!canReachStudents(staff)) {
    throw new HttpError(403, 'Only the Registrar, the Bursar, the Principal and the Deputy can see what was sent to a student.');
  }
  const student = await tools.read(env, `students/${studentId}`);
  if (!student) throw new HttpError(404, 'Student not found.');
  const mine = studentAudiences(student, studentId);
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'student_notices' }],
    orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'DESCENDING' }],
    limit: 200,
  });
  return json({
    documents: rows
      .filter((n) => n.file && n.audience?.some((key) => mine.has(key)))
      .slice(0, 50)
      .map((n) => ({
        id: n.id, title: n.title, fromName: n.fromName, createdAt: n.createdAt,
        ...(n.eventDate ? { eventDate: n.eventDate } : {}),
        fileName: n.file.name,
        audience: n.audience.find((key) => mine.has(key)),
      })),
  });
}

// A sender opens the file of a notice that was sent to a student.
export async function staffNoticeFile(request, env, tools, id) {
  const { uid, staff } = await customStaff(request, env, tools);
  const notice = await tools.read(env, `student_notices/${id}`);
  // Custom staff open only the files they sent themselves; a file sent to one
  // student is not theirs to open.
  if (!notice?.file || (!canReachStudents(staff) && notice.fromUid !== uid)) {
    throw new HttpError(404, 'File not found.');
  }
  return download(env, { key: notice.file.key, name: notice.file.name });
}
