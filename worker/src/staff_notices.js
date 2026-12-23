// Notices from custom-position staff (a chaplain, an askari, a matron...) to
// students: one class, one set or one student, typed or as an uploaded file.
// The sender never reads the students collection. They get names and
// class/set only, from here, and the rules stay closed to them.
//
//   GET /student/notices/targets
//   PUT /student/notices/file/{requestId}/{name}   (upload first, then send)
//   POST /student/notices   with {scope}, see sendStaffNotice
//   GET /student/notices/{id}/file                 the student opens it

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { signedIn } from './student_account.js';
import { STUDYING, studentLink, studentSession } from './student_session.js';
import { upload, download } from './file_store.js';
import { scopeAudience, studentAudiences } from './student_notice_audience.js';

// A guard against spam: one sender, one day (Kampala time).
export const DAILY_LIMIT = 20;
const dayKey = () => new Date(Date.now() + 3 * 3600 * 1000).toISOString().slice(0, 10);

const REQUEST_ID = /^[A-Za-z0-9_-]{16,80}$/;
const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

export const noticeFileKey = (requestId, name) => `student-notices/${requestId}/${name}`;

// Custom-position staff, the Registrar and the Bursar send files and notices.
// The Principal's access is unchanged: he is not listed.
const SENDERS = ['staffMember', 'registrar', 'bursar'];

async function customStaff(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const staff = await tools.read(env, `staff/${sub}`);
  if (staff?.status !== 'active' || !SENDERS.includes(staff.role)) {
    throw new HttpError(403, 'Only staff with a position, the Registrar or the Bursar can send this.');
  }
  return { uid: sub, staff };
}

const studying = (s) =>
  STUDYING.includes(s.status ?? 'active') && !s.movedTo;

// Names and class/set, nothing else.
export async function staffNoticeTargets(request, env, tools) {
  await customStaff(request, env, tools);
  const rows = await tools.query(env, '', { from: [{ collectionId: 'students' }] });
  const students = rows.filter(studying).map((s) => ({
    id: s.id, name: s.name, programme: s.programType, year: Number(s.year),
    setNumber: s.setNumber ?? null,
  }));
  students.sort((a, b) => String(a.name).localeCompare(String(b.name)));
  return json({ students });
}

export async function uploadStaffNoticeFile(request, env, tools, requestId, name) {
  const { uid } = await customStaff(request, env, tools);
  if (!REQUEST_ID.test(requestId) || !name || name === '.' || name === '..' ||
      name.length > 200 || /[\/\\\u0000-\u001f]/.test(name)) {
    throw new HttpError(400, 'That file name cannot be used.');
  }
  return upload(request, env, { key: noticeFileKey(requestId, name), name }, { uid });
}

function validDay(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

export async function sendStaffNotice(request, env, tools) {
  const { uid, staff } = await customStaff(request, env, tools);
  const input = await jsonBody(request);
  const title = typeof input.title === 'string' ? input.title.trim() : '';
  let body = typeof input.body === 'string' ? input.body.trim() : '';
  const fileName = typeof input.fileName === 'string' ? input.fileName : '';
  const audience = scopeAudience(input.scope);
  // An optional date the notice is about: a placement, a match, an event.
  const eventDate = input.eventDate ?? null;
  if (eventDate !== null && !validDay(eventDate)) {
    throw new HttpError(400, 'Choose a real date, or leave it out.');
  }
  if (!title || title.length > 100 || body.length > 1000 || (!body && !fileName) ||
      !audience || typeof input.requestId !== 'string' ||
      !REQUEST_ID.test(input.requestId)) {
    throw new HttpError(400, 'Choose who it is for, add a title, and type a message or attach a file.');
  }
  if (input.scope.kind === 'student') {
    const student = await tools.read(env, `students/${input.scope.studentId}`);
    if (!student || !studying(student)) {
      throw new HttpError(404, 'That student is not studying now.');
    }
  }
  let file;
  if (fileName) {
    const key = noticeFileKey(input.requestId, fileName);
    const stored = await env.BUCKET.head(key);
    if (!stored || stored.customMetadata?.uploadedBy !== uid) {
      throw new HttpError(400, 'Upload the file before sending.');
    }
    file = { name: fileName, key };
    if (!body) body = `File: ${fileName}`;
  }
  const fromName = staff.position ? `${staff.name}, ${staff.position}` : staff.name || 'School';
  const counter = `staff_notice_daily/${uid}_${dayKey()}`;
  const used = (await tools.read(env, counter))?.count ?? 0;
  if (used >= DAILY_LIMIT) {
    throw new HttpError(429, `You have sent ${DAILY_LIMIT} notices today. Try again tomorrow.`);
  }
  const created = await tools.createDocument(env, 'student_notices', input.requestId, {
    title, body, audience: [audience], fromUid: uid, fromName,
    createdAt: new Date(), ...(file ? { file } : {}),
    ...(eventDate ? { eventDate } : {}),
  });
  if (!created) throw new HttpError(409, 'This notice was already sent.');
  await tools.writeDocument(env, counter, { count: used + 1, uid, day: dayKey() });
  let failed = 0;
  try {
    const result = await tools.sendPush(env, { topic: `school_${audience}` }, {
      id: input.requestId, title, body, sensitive: false, fromName,
    });
    if (!result.sent) failed++;
  } catch (error) {
    failed++;
    console.error('Student push failed', error.message);
  }
  return json({ saved: true, pushFailed: failed });
}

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
  await customStaff(request, env, tools);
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
  await customStaff(request, env, tools);
  const notice = await tools.read(env, `student_notices/${id}`);
  if (!notice?.file) throw new HttpError(404, 'File not found.');
  return download(env, { key: notice.file.key, name: notice.file.name });
}
