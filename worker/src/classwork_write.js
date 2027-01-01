// Part of classwork.js: split out so each file stays short. classwork.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { json, signedIn } from './student_account.js';
import { MIN_PUBLIC, assignedTutor, notify } from './classwork_common.js';

async function create(env, tools, uid, input) {
  const { subjectId, outOf } = input;
  const title = typeof input.title === 'string' ? input.title.trim() : '';
  if (typeof subjectId !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(subjectId) ||
      !title || title.length > 80 || !Number.isInteger(outOf) || outOf < 1 || outOf > 1000) {
    throw new HttpError(400, 'Enter a name and what it is marked out of.');
  }
  const tutor = await assignedTutor(env, tools, uid, subjectId);
  if (!tutor) throw new HttpError(403, 'You are not assigned to this subject.');
  const subject = await tools.read(env, `subjects/${subjectId}`);
  if (!subject) throw new HttpError(404, 'That subject no longer exists.');
  const id = crypto.randomUUID();
  const item = {
    subjectId, subjectName: subject.name, programType: subject.programType,
    year: Number(subject.year), semester: Number(subject.semester),
    tutorId: uid, tutorName: tutor.name || 'Tutor', title, outOf,
    marks: {}, published: false, share: '', createdAt: new Date(),
  };
  await tools.writeDocument(env, `classwork/${id}`, item);
  const sent = await notify(env, tools, { ...item, id }, 'new',
    `New classwork: ${title}`, `${subject.name}. Hand in your paper to ${item.tutorName}.`);
  return json({ id, pushFailed: !sent });
}

export async function change(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const input = await jsonBody(request);
  if (input.action === 'create') return create(env, tools, sub, input);
  const { id, action } = input;
  if (typeof id !== 'string' || !/^[A-Za-z0-9-]{1,64}$/.test(id)) {
    throw new HttpError(400, 'Invalid request.');
  }
  const item = await tools.read(env, `classwork/${id}`);
  if (!item || item.tutorId !== sub || !(await assignedTutor(env, tools, sub, item.subjectId))) {
    throw new HttpError(403, 'You do not have access.');
  }
  const save = (next) => tools.writeDocument(env, `classwork/${id}`,
    { ...next, createdAt: new Date(next.createdAt) });
  if (action === 'marks') {
    const entries = Object.entries(input.marks || {});
    if (entries.length > 500 || entries.some(([, m]) =>
      typeof m !== 'number' || m < 0 || m > item.outOf)) {
      throw new HttpError(400, `Marks must be from 0 to ${item.outOf}.`);
    }
    await save({ ...item, marks: Object.fromEntries(entries) });
    return json({ saved: true });
  }
  if (action === 'publish') {
    if (!Object.keys(item.marks || {}).length) throw new HttpError(400, 'Save some marks first.');
    await save({ ...item, published: true });
    const sent = await notify(env, tools, { ...item, id }, 'marks',
      `Marks out: ${item.title}`, `${item.subjectName}. Open Classwork to see your mark.`);
    return json({ saved: true, pushFailed: !sent });
  }
  if (action === 'share') {
    if (!item.published || !['', 'class', 'everyone'].includes(input.share)) {
      throw new HttpError(400, 'Publish the marks first.');
    }
    if (input.share === 'everyone' && Object.keys(item.marks).length < MIN_PUBLIC) {
      throw new HttpError(400, `The public sees groups of ${MIN_PUBLIC} or more only.`);
    }
    await save({ ...item, share: input.share });
    return json({ saved: true });
  }
  if (action === 'delete') {
    if (item.published) throw new HttpError(400, 'Published work cannot be deleted.');
    await tools.deleteDocument(env, `classwork/${id}`);
    return json({ saved: true });
  }
  throw new HttpError(400, 'Invalid request.');
}
