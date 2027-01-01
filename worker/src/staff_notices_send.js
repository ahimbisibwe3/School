// Part of staff_notices.js: split out so each file stays short. staff_notices.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { scopeAudience } from './student_notice_audience.js';
import { DAILY_LIMIT, REQUEST_ID, SENDER_TITLES, canReachStudents, customStaff, dayKey, json, noticeFileKey, studying, validDay } from './staff_notices_common.js';

// The student page sends here. This endpoint can reach one student and
// nobody else, so the lock holds even for a direct request.
export const sendOneStudentNotice = (request, env, tools) =>
  sendStaffNotice(request, env, tools, { oneStudentOnly: true });

export async function sendStaffNotice(request, env, tools, { oneStudentOnly = false } = {}) {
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
  if (oneStudentOnly && input.scope.kind !== 'student') {
    throw new HttpError(400, 'This notice can only go to one student.');
  }
  if (input.scope.kind === 'student') {
    // Custom staff write to a class or a set; one student is for the Registrar,
    // the Bursar, the Principal and the Deputy.
    if (!canReachStudents(staff)) {
      throw new HttpError(403, 'Only the Registrar, the Bursar, the Principal and the Deputy can write to one student.');
    }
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
  const title_ = staff.position || SENDER_TITLES[staff.role];
  const fromName = title_ ? `${staff.name}, ${title_}` : staff.name || 'School';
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
