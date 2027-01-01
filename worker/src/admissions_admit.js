import { HttpError } from './common.js';
import { body, json, requireAdmissionsStaff } from './admissions_common.js';
import { cleanNumber, findStudent } from './student_account.js';
import { tellApplicant } from './admissions_decision.js';
import { activeWith, tell } from './approval_events.js';
import { clearedOffer } from './admissions_letter.js';

// Notes which student record the application became. The record itself is
// created by the app under the Registrar's own rules.
export async function markAdmitted(request, env, tools, id) {
  const caller = await requireAdmissionsStaff(request, env, tools);
  const given = await body(request);
  const number = cleanNumber(given.admissionNumber);
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  if (record.interview?.result !== 'passed') {
    throw new HttpError(409, 'Record a passed interview first.');
  }
  // The letter always goes through its stages: details typed here are
  // ignored, and an application with no cleared letter cannot be admitted, so
  // the Bursar's gate cannot be skipped. A retry after a lost reply finds the
  // letter already sent and keeps the saved offer.
  const cleared = record.letter && !record.admittedNumber ? await clearedOffer(env, tools, record) : null;
  const offer = cleared ? cleared.offer : record.admittedNumber ? record.offer : null;
  if (!offer) throw new HttpError(409, 'Save the letter and submit it for review first.');
  if (record.admittedNumber && record.admittedNumber !== number) {
    throw new HttpError(409, `Already admitted as ${record.admittedNumber}.`);
  }
  if (record.stage === 'rejected') {
    throw new HttpError(409, 'This application was rejected. Reopen it before admitting.');
  }
  if (!number || !(await findStudent(env, tools, number))) {
    throw new HttpError(409, 'There is no student with that number.');
  }
  const first = !record.admittedNumber;
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    admittedNumber: number, admittedBy: caller.uid, admittedAt: new Date(), offer,
    ...(cleared ? { letter: { ...record.letter, status: 'sent', sentBy: caller.uid, sentAt: new Date() } } : {}),
  });
  if (first) {
    await tellApplicant(env, tools, id);
    await keepLetterTuition(env, tools, number, offer);
    await tellBursarsToOpenFee(env, tools, id, record, number, offer);
  }
  return json({ admittedNumber: number });
}

// What the letter promised, kept where the Bursar's Add fee screen can read it.
async function keepLetterTuition(env, tools, number, offer) {
  const tuition = offer.tuition?.total;
  if (!Number.isFinite(tuition)) return;
  const key = number.toUpperCase().replace(/[^A-Z0-9]/g, '-');
  try {
    await tools.mergeDocument(env, `letter_tuition/${key}`, { tuition });
  } catch (error) {
    console.error('Letter tuition not kept', error.message);
  }
}

// Payment codes come from the school's payment provider and only the Bursar
// can open a fee record, so the Bursar is told who needs one and the tuition
// the letter promised (frozen at sending, whatever the class says later). The
// student is already admitted; a failed notice is only logged.
async function tellBursarsToOpenFee(env, tools, id, record, number, offer) {
  try {
    const tuition = offer.tuition?.total;
    const amount = Number.isFinite(tuition) ? ` Tuition in the letter: UGX ${tuition.toLocaleString('en-US')}.` : '';
    await tell(env, tools, await activeWith(env, tools, ['bursar']), (person) => ({
      id: `admfee_${id}_${person.id}`,
      kind: 'admission_application',
      title: 'New student needs a fee record',
      body: `${record.fullName} was admitted as ${number} (${offer.className}).${amount} ` +
        'Add their payment code to open the fee record.',
      fromUid: 'system',
      fromName: record.fullName,
      ref: { type: 'new_student_fee', id },
    }));
  } catch (error) {
    console.error('Admission fee notice failed', error.message);
  }
}
