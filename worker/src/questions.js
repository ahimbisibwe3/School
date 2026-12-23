// Student questions about a tutor's file.
//
//   POST /questions              {itemId, text}  a student with a PIN session
//   GET  /questions/{id}/photo   a tutor who may answer that question
//
// Only this Worker creates a question: the names, subject and topic come from
// the records, never from the app.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { kampalaDay } from './fees.js';
import { STUDYING, studentLink, studentSession } from './student_session.js';
import { alertTutors } from './question_alerts.js';

export const DAILY_QUESTIONS = 5;

const MAX_TEXT = 500;

export const ID = /^[A-Za-z0-9_-]{1,128}$/;

export async function caller(request, env, tools) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  return tools.verifyIdTokenClaims(header.slice(7), env.FIREBASE_PROJECT_ID);
}

export const covers = (assignment, topic) => {
  const topics = assignment?.topics || [];
  return topics.length === 0 || topics.includes(topic);
};

export async function askQuestion(request, env, tools) {
  const claims = await caller(request, env, tools);
  const link = await studentLink(env, claims.sub, tools.read);
  if (!link) throw new HttpError(403, 'Only students can ask questions.');
  const { student, admissionKey } = await studentSession(env, claims, link, tools.read);
  if (!STUDYING.includes(student.status)) throw new HttpError(403, 'You do not have access.');

  const body = await jsonBody(request);
  const text = typeof body.text === 'string' ? body.text.trim() : '';
  if (!text || text.length > MAX_TEXT) {
    throw new HttpError(400, `Write a question of up to ${MAX_TEXT} characters.`);
  }
  const gone = new HttpError(404, 'That file is not available.');
  if (typeof body.itemId !== 'string' || !ID.test(body.itemId)) throw gone;
  const item = await tools.read(env, `content_items/${body.itemId}`);
  if (!item || item.isArchived === true) throw gone;
  const subject = await tools.read(env, `subjects/${item.subjectId}`);
  if (!subject?.programType || subject.programType !== student.programType) throw gone;

  const day = kampalaDay();
  const used = await tools.increment(
    env, `claim_attempts/question_${admissionKey}_${day}`, 'failures', 1);
  if (used > DAILY_QUESTIONS) {
    throw new HttpError(429,
      `You have asked ${DAILY_QUESTIONS} questions today. Try again tomorrow.`);
  }

  const id = crypto.randomUUID();
  const topic = item.topic || '';
  await tools.createDocument(env, 'student_questions', id, {
    admissionKey,
    studentName: student.name || 'Student',
    subjectId: item.subjectId,
    topic,
    itemId: body.itemId,
    itemName: item.fileName || 'File',
    text,
    createdAt: new Date(),
    status: 'open',
    removed: false,
  });
  // The question is saved; a failed alert must not lose it.
  try {
    await alertTutors(env, tools, id, item.subjectId, topic, subject.name);
  } catch (error) {
    console.error('Question alert failed', error.message);
  }
  return Response.json({ id });
}

export { questionPhoto } from './question_alerts.js';
