// Classwork: a tutor's own marked-on-paper work for one class. Everything goes
// through here with the service account; the rules deny apps the collection.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { json, signedIn } from './student_account.js';
import { STUDYING, guardianStudent, studentLink, studentSession } from './student_session.js';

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

const summary = (item) => ({
  id: item.id, title: item.title, subjectName: item.subjectName,
  programType: item.programType, year: item.year, semester: item.semester,
  outOf: item.outOf, published: item.published, share: item.share,
});

const where = (collectionId, field, value) => ({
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
async function assignedTutor(env, tools, uid, subjectId) {
  const tutor = await tools.read(env, `tutors/${uid}`);
  if (tutor?.status !== 'active') return null;
  return (await tools.read(env, `tutor_assignments/${uid}_${subjectId}`)) ? tutor : null;
}

async function notify(env, tools, item, kind, title, body) {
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

async function subjectWork(request, env, tools, subjectId) {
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

async function change(request, env, tools) {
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

// The signed-in student's classwork: their class only, their own mark only.
async function mine(request, env, tools) {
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

async function publicList(env, tools) {
  const rows = await tools.query(env, '', where('classwork', 'share', 'everyone'));
  return json({
    items: rows
      .filter((i) => i.published && Object.keys(i.marks || {}).length >= MIN_PUBLIC)
      .map((i) => ({ ...summary(i), performance: performance(i) })),
  });
}

export function classworkRoute(request, env, pathname, tools) {
  if (pathname !== '/classwork' && !pathname.startsWith('/classwork/')) return undefined;
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  if (pathname === '/classwork') {
    only('POST');
    return change(request, env, tools);
  }
  only('GET');
  if (pathname === '/classwork/mine') return mine(request, env, tools);
  if (pathname === '/classwork/public') return publicList(env, tools);
  const subject = pathname.match(/^\/classwork\/subject\/([A-Za-z0-9_-]{1,128})$/);
  if (subject) return subjectWork(request, env, tools, subject[1]);
  throw new HttpError(404, 'Not found.');
}
