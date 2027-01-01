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
import { jsonBody } from './notification_recipients.js';
import { cleanPlacement, placementProblem } from './placements_check.js';
import { MAX_BULK, REQUEST_ID, STUDENT_ID, json } from './placements_common.js';
import { notify, registrarWriter, studying, writeOne } from './placements_write.js';
export { MAX_BULK, MAX_HOSPITAL, MAX_TEXT, placementKey, realDay, semesterWindows } from './placements_common.js';
export { placementProblem, overlapProblem } from './placements_check.js';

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
