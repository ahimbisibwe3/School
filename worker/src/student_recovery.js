// A linked student account follows a re-entered student to the new record.
// There is no way to move an account to another admission number by hand, and
// a number once given is never freed.

import { admissionKey } from './student_account.js';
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
