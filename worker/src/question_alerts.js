import { activeTutor } from './tutor_record.js';
import { HttpError } from './common.js';
import { ID, caller, covers } from './questions.js';

// A notice and a push to every tutor who may answer. Neither names the
// student or repeats the question.
export async function alertTutors(env, tools, questionId, subjectId, topic, subjectName) {
  const assignments = await tools.query(env, '', {
    from: [{ collectionId: 'tutor_assignments' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'subjectId' }, op: 'EQUAL', value: { stringValue: subjectId },
      },
    },
    limit: 10,
  });
  const title = 'New student question';
  const body = `A student asked a question in ${subjectName || 'your subject'}.`;
  for (const assignment of assignments) {
    const uid = assignment.tutorId;
    if (!covers(assignment, topic)) continue;
    if (!(await activeTutor(env, tools, uid))) continue;
    const noticeId = `question_${questionId}_${uid}`;
    await tools.createDocument(env, 'notices', noticeId, {
      toUid: uid,
      kind: 'student_question',
      title,
      body,
      sensitive: false,
      fromName: 'CONFIGSCH',
      ref: { type: 'student_question', id: questionId },
      createdAt: new Date(),
      readAt: null,
    });
    const devices = await tools.query(env, `/notification_devices/${uid}`, {
      from: [{ collectionId: 'tokens' }],
    });
    for (const device of devices) {
      if (typeof device.token !== 'string') continue;
      const result = await tools.sendPush(env, device.token, {
        id: noticeId, title, body, sensitive: false, fromName: 'CONFIGSCH',
      });
      if (result.invalid) {
        await tools.deleteDocument(env, `notification_devices/${uid}/tokens/${device.id}`);
      }
    }
  }
}

// The asker's own daily photo, only through a question this tutor may answer.
// Never the official photo.
export async function questionPhoto(request, env, tools, id) {
  const { sub } = await caller(request, env, tools);
  const denied = new HttpError(403, 'You do not have access.');
  if (!ID.test(id)) throw denied;
  const question = await tools.read(env, `student_questions/${id}`);
  if (!question || question.removed === true) throw denied;
  if (!(await activeTutor(env, tools, sub))) throw denied;
  const assignment = await tools.read(env, `tutor_assignments/${sub}_${question.subjectId}`);
  if (!assignment || !covers(assignment, question.topic)) throw denied;
  const photo = (await tools.read(env, `student_profiles/${question.admissionKey}`))?.photo;
  if (!photo) throw new HttpError(404, 'No photo.');
  return new Response(photo, {
    headers: { 'Content-Type': 'image/jpeg', 'Cache-Control': 'private, no-store' },
  });
}
