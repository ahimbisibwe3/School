// Part of placements.js: split out so each file stays short. placements.js re-exports it.
import { HttpError } from './common.js';
import { bearerToken } from './notification_recipients.js';
import { STUDYING } from './student_session.js';
import { MAX_BULK, placementKey } from './placements_common.js';
import { overlapProblem } from './placements_check.js';

export async function registrarWriter(request, env, tools) {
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

export const studying = (s) => STUDYING.includes(s?.status ?? 'active') && !s?.movedTo;

export async function notify(env, tools, who, studentId, noticeId, placement, headline) {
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

export async function writeOne(env, tools, who, number, id, placement) {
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
