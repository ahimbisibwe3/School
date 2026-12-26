// Placing many students at once. A placement is one document per student
// under student_placements/{key}/items/{id}; the rules already check each
// one's dates and that it lies inside a semester, and the Registrar writes a
// single placement from the app. This is for the bulk: it writes the same
// documents for up to MAX_BULK students and tells each one, which the app
// cannot do (notices are written by the Worker). It checks, for each student:
//
//   - studying now;
//   - the dates are real, the end is not before the start, and the placement
//     lies wholly inside one semester (this one or the next, never across
//     the break), exactly as the rules require;
//   - it does not overlap another placement of the same student, which the
//     rules cannot see.
//
//   POST /placements/assign  { requestId, studentIds[], placement }
//
// The Registrar, and a Registrar assistant while the Registrar's Auto-verify
// is on, may call it.

import { HttpError } from './common.js';
import { bearerToken, jsonBody } from './notification_recipients.js';
import { STUDYING } from './student_session.js';

// 5 reads and writes per student, and 50 Worker subrequests a run on the free
// plan: eight at a time stay inside it. The app sends them in rounds.
export const MAX_BULK = 8;
export const MAX_HOSPITAL = 100;
export const MAX_TEXT = 2000;

const REQUEST_ID = /^[A-Za-z0-9_-]{16,50}$/;
const STUDENT_ID = /^[A-Za-z0-9_-]{4,80}$/;
const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

// The student's placements document: the same key the app uses.
export const placementKey = (number) =>
  number.includes('/') ? number.replaceAll('/', '_') : `N_${number}`;

export function realDay(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

/** The semesters a placement may be in: this one and the next, when set. */
export function semesterWindows(calendar) {
  const windows = [];
  const add = (name, start, end) => {
    if (realDay(start) && realDay(end) && end > start) windows.push({ name, start, end });
  };
  add('this semester', calendar?.startsOn, calendar?.endsOn);
  add('the next semester', calendar?.nextStartsOn, calendar?.nextEndsOn);
  return windows;
}

/** Null when the dates are fine, else what is wrong (as shown to the Registrar). */
export function placementProblem(start, end, calendar) {
  if (!realDay(start) || !realDay(end)) return 'Choose a real start and end date.';
  if (end < start) return 'The end date is before the start date.';
  const windows = semesterWindows(calendar);
  if (windows.length === 0) {
    return 'Set the semester dates first (Registrar, Semester calendar).';
  }
  if (windows.some((w) => start >= w.start && end <= w.end)) return null;
  const first = windows[0];
  const starting = windows.find((w) => start >= w.start && start <= w.end);
  if (starting) return `The placement ends after ${starting.name} (ends ${starting.end}).`;
  if (start < first.start) return `The placement starts before the semester (starts ${first.start}).`;
  const last = windows[windows.length - 1];
  if (start > last.end) return `The placement starts after ${last.name} ends (${last.end}).`;
  return 'The placement falls between two semesters. Placements cannot run through the break.';
}

/** Null when free, else the placement it collides with. [items] is a list. */
export function overlapProblem(items, id, start, end) {
  for (const other of items ?? []) {
    if (other.id === id || typeof other.startDate !== 'string') continue;
    if (start <= other.endDate && other.startDate <= end) {
      return `It overlaps the placement at ${other.hospital} (${other.startDate} to ${other.endDate}).`;
    }
  }
  return null;
}

function cleanPlacement(raw) {
  const text = (v) => (typeof v === 'string' ? v.trim() : '');
  const placement = {
    hospital: text(raw?.hospital),
    activities: text(raw?.activities),
    experience: text(raw?.experience),
    startDate: raw?.startDate,
    endDate: raw?.endDate,
  };
  if (placement.hospital.length < 1 || placement.hospital.length > MAX_HOSPITAL ||
      placement.activities.length < 1 || placement.activities.length > MAX_TEXT ||
      placement.experience.length < 1 || placement.experience.length > MAX_TEXT) {
    throw new HttpError(400, 'Enter the hospital, the activities and the experience to gain.');
  }
  return placement;
}

async function registrarWriter(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status !== 'active') throw new HttpError(403, 'Only the Registrar can place students.');
  const roles = Array.isArray(staff.roles) ? staff.roles : [];
  const registrar = staff.role === 'registrar';
  const assistant = staff.role === 'staffMember' && roles.includes('registrarAssistant');
  if (!registrar && !assistant) throw new HttpError(403, 'Only the Registrar can place students.');
  if (assistant) {
    const switches = await tools.read(env, 'settings/autoVerify');
    if (switches?.registrar === false) {
      throw new HttpError(403, 'The Registrar must approve this change.');
    }
  }
  return {
    uid,
    name: staff.name || 'Registrar',
    from: `${staff.name || 'Registrar'}, ${staff.position || 'Registrar'}`,
  };
}

const studying = (s) => STUDYING.includes(s?.status ?? 'active') && !s?.movedTo;

async function notify(env, tools, who, studentId, noticeId, placement, headline) {
  const body = `${headline} ${placement.hospital}, ${placement.startDate} to ${placement.endDate}. ` +
    `Activities: ${placement.activities}`.slice(0, 400);
  const created = await tools.createDocument(env, 'student_notices', noticeId, {
    title: 'Clinical placement', body: body.slice(0, 1000),
    audience: [`s_${studentId}`], fromUid: who.uid, fromName: who.from,
    createdAt: new Date(), eventDate: placement.startDate,
  });
  if (!created) return true;
  try {
    const result = await tools.sendPush(env, { topic: `school_s_${studentId}` }, {
      id: noticeId, title: 'Clinical placement', body, sensitive: false, fromName: who.from,
    });
    return result.sent !== false;
  } catch (error) {
    console.error('Placement push failed', error.message);
    return false;
  }
}

/** Checks one placement against the semesters and the student's others, then writes it. */
async function writeOne(env, tools, who, number, id, placement) {
  const key = placementKey(number);
  const items = await tools.query(env, `/student_placements/${key}`, {
    from: [{ collectionId: 'items' }],
  });
  const problem = overlapProblem(items, id, placement.startDate, placement.endDate);
  if (problem) return { problem };
  await tools.writeDocument(env, `student_placements/${key}/items/${id}`, {
    admissionNumber: number,
    ...placement,
    updatedBy: who.uid,
    updatedAt: new Date(),
  });
  return {};
}

/** One placement for up to MAX_BULK students; each is checked on its own. */
export async function assignPlacement(request, env, tools) {
  const who = await registrarWriter(request, env, tools);
  const input = await jsonBody(request);
  const ids = input.studentIds;
  if (!Array.isArray(ids) || ids.length === 0 || ids.length > MAX_BULK ||
      new Set(ids).size !== ids.length ||
      !ids.every((v) => typeof v === 'string' && STUDENT_ID.test(v)) ||
      typeof input.requestId !== 'string' || !REQUEST_ID.test(input.requestId)) {
    throw new HttpError(400, `Choose up to ${MAX_BULK} students.`);
  }
  const placement = cleanPlacement(input.placement);
  const calendar = await tools.read(env, 'settings/semester');
  const dateProblem = placementProblem(placement.startDate, placement.endDate, calendar);
  if (dateProblem) throw new HttpError(400, dateProblem);
  const id = `pl_${input.requestId}`;
  const placed = [];
  const skipped = [];
  let pushFailed = 0;
  for (const studentId of ids) {
    const student = await tools.read(env, `students/${studentId}`);
    if (!student || !studying(student) || typeof student.admissionNumber !== 'string') {
      skipped.push({ studentId, name: student?.name ?? '', reason: 'Not studying now.' });
      continue;
    }
    const result = await writeOne(env, tools, who, student.admissionNumber, id, placement);
    if (result.problem) {
      skipped.push({ studentId, name: student.name ?? '', reason: result.problem });
      continue;
    }
    placed.push(studentId);
    const ok = await notify(env, tools, who, studentId, `${id}_${studentId}`.slice(0, 120),
      placement, 'You are placed at');
    if (!ok) pushFailed++;
  }
  return json({ placed, skipped, pushFailed });
}
