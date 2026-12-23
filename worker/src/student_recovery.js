// A linked student account: re-entry under a new number and the Registrar's
// corrections.
//
//   POST /student/relink     {admissionNumber, newAdmissionNumber}  Registrar,
//                             Principal, Deputy

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { cleanNumber, findStudent, requireLinkAdmin, admissionKey } from './student_account.js';
import { moveSome } from './student_question_move.js';

// The link, with `questionsFrom` listing old keys whose questions are still
// being moved (finished on the student's next status check).
function saveLink(env, tools, uid, link, questionsFrom) {
  return tools.writeDocument(env, `student_links/${uid}`, {
    studentId: link.studentId,
    admissionNumber: link.admissionNumber,
    admissionKey: link.admissionKey,
    linkedAt: link.linkedAt ? new Date(link.linkedAt) : new Date(),
    ...(questionsFrom.length ? { questionsFrom } : {}),
  });
}

// Moves a link to another student record. False when that number already
// belongs to a different account.
async function moveLink(env, tools, uid, studentId, student) {
  const key = admissionKey(student.admissionNumber);
  const created = await tools.createDocument(env, 'student_link_owners', key, {
    uid, linkedAt: new Date(),
  });
  if (!created && (await tools.read(env, `student_link_owners/${key}`))?.uid !== uid) {
    return false;
  }
  const existing = await tools.read(env, `student_links/${uid}`);
  const old = existing?.admissionKey;
  const profile = old && old !== key
    ? await tools.read(env, `student_profiles/${old}`) : null;
  if (profile?.photo) {
    await tools.writeDocument(env, `student_profiles/${key}`, {
      photo: profile.photo, updatedAt: new Date(),
    });
    await tools.deleteDocument(env, `student_profiles/${old}`);
  }
  // Keys still waiting from an earlier move come first, then the one just left.
  const sources = [...new Set([
    ...(existing?.questionsFrom ?? []),
    ...(old && old !== key ? [old] : []),
  ])].filter((from) => from !== key);
  const left = await moveSome(env, tools, sources, key);
  await saveLink(env, tools, uid, {
    studentId, admissionNumber: student.admissionNumber, admissionKey: key,
  }, left);
  return true;
}

// A re-entered student has a new record; the old one points at it
// (`movedToId`). The link and the PIN follow. The old number keeps its owner,
// so nobody else can claim it.
export async function followReentry(env, tools, uid, link) {
  let current = link;
  let moved = false; // a batch of questions already went this call
  for (let hops = 0; current && hops < 5; hops++) {
    const record = await tools.read(env, `students/${current.studentId}`);
    if (!record?.movedToId) break;
    const next = await tools.read(env, `students/${record.movedToId}`);
    if (!next || !(await moveLink(env, tools, uid, record.movedToId, next))) break;
    moved = true;
    current = await tools.read(env, `student_links/${uid}`);
  }
  // Questions that did not all fit in one batch follow on later checks, one
  // batch per call.
  if (!moved && current?.questionsFrom?.length) {
    const left = await moveSome(env, tools, current.questionsFrom, current.admissionKey);
    await saveLink(env, tools, uid, current, left);
    current = await tools.read(env, `student_links/${uid}`);
  }
  return current;
}

export async function relink(request, env, tools) {
  const sub = await requireLinkAdmin(request, env, tools);
  const body = await jsonBody(request);
  const from = cleanNumber(body.admissionNumber);
  const to = cleanNumber(body.newAdmissionNumber);
  if (!from || !to || from === to) throw new HttpError(400, 'Enter both admission numbers.');
  const fromKey = admissionKey(from);
  const owner = await tools.read(env, `student_link_owners/${fromKey}`);
  const link = owner?.uid ? await tools.read(env, `student_links/${owner.uid}`) : null;
  if (!link) throw new HttpError(404, 'That admission number is not linked.');
  const student = await findStudent(env, tools, to);
  if (!student || student.movedToId) throw new HttpError(404, 'No current student has the new number.');
  if (!(await moveLink(env, tools, owner.uid, student.id, student))) {
    throw new HttpError(409, 'The new number is already linked to another account.');
  }
  await tools.deleteDocument(env, `student_link_owners/${fromKey}`);
  await tools.setPinClaim(env, owner.uid, 0);
  console.log(`student relinked ${fromKey} to ${admissionKey(to)} by ${sub}`);
  return Response.json({ relinked: true });
}
