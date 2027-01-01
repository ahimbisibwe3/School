// Finding a student to report. Any verified staff member (a tutor, a custom
// position, the Bursar, the Principal) may file a discipline case, but none of
// them but the Registrar side may read the students collection. So they ask
// here: one admission number in, the number and the name out, only for a
// student who is studying now. Nothing else about the student leaves.
//
//   POST /discipline/student   {admissionNumber}   ->   {admissionNumber, name}

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { signedIn, findStudent, cleanNumber } from './student_account.js';
import { STUDYING } from './student_session.js';

// A guard against guessing numbers: one person, one day (Kampala time).
export const LOOKUP_DAILY_LIMIT = 60;
const dayKey = () => new Date(Date.now() + 3 * 3600 * 1000).toISOString().slice(0, 10);

export async function disciplineStudent(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const staff = await tools.read(env, `staff/${sub}`);
  // Verified staff only: an active record, and not a Director.
  if (staff?.status !== 'active' || staff.role === 'director') {
    throw new HttpError(403, 'Only verified staff can report a case.');
  }
  const input = await jsonBody(request);
  const number = cleanNumber(input.admissionNumber);
  if (number.length < 3 || number.length > 30) {
    throw new HttpError(400, 'Type the admission number.');
  }
  const counter = `discipline_lookup_daily/${sub}_${dayKey()}`;
  const used = (await tools.read(env, counter))?.count ?? 0;
  if (used >= LOOKUP_DAILY_LIMIT) {
    throw new HttpError(429, 'Too many lookups today. Try again tomorrow.');
  }
  await tools.writeDocument(env, counter, { count: used + 1, uid: sub, day: dayKey() });
  const student = await findStudent(env, tools, number);
  if (!student || student.movedTo || !STUDYING.includes(student.status ?? 'active')) {
    throw new HttpError(404, 'No student has this number.');
  }
  return new Response(JSON.stringify({
    admissionNumber: student.admissionNumber, name: student.name,
  }), { headers: { 'Content-Type': 'application/json' } });
}
