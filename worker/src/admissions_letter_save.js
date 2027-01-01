// Part of admissions_letter.js: split out so each file stays short. admissions_letter.js re-exports it.
import { HttpError } from './common.js';
import { body, json, requireAdmissionsStaff } from './admissions_common.js';
import { notify } from './admissions_payment.js';
import { day, text } from './admissions_applicant_text.js';
import { classSetup, mustBeOpen, openApplication } from './admissions_letter_setup.js';

export async function saveLetter(request, env, tools, id) {
  const staff = await requireAdmissionsStaff(request, env, tools);
  const given = await body(request);
  const record = await openApplication(env, tools, id);
  mustBeOpen(record);
  if (record.interview?.result !== 'passed') {
    throw new HttpError(409, 'Record a passed interview first.');
  }
  const track = text(given.track, 40, 'programme', { min: 1 });
  await classSetup(env, tools, track);
  const subjects = Array.isArray(given.subjects)
    ? given.subjects.map((s) => text(s, 80, 'subject', { min: 1 })) : [];
  if (subjects.length < 1 || subjects.length > 30) {
    throw new HttpError(400, 'List the subjects to study (1 to 30).');
  }
  const letter = {
    status: 'draft',
    track,
    semester: text(given.semester, 60, 'semester', { min: 1 }),
    className: text(given.className, 80, 'class', { min: 1 }),
    startDate: day(given.startDate, 'starting date'),
    subjects,
    schoolInfo: text(given.schoolInfo, 2000, 'school information'),
    draftedBy: staff.uid,
    draftedAt: new Date(),
  };
  await tools.mergeDocument(env, `admission_applications/${id}`, { letter });
  return json({ status: letter.status });
}

/** The Registrar's office puts the finished draft up for review. */

export async function submitLetter(request, env, tools, id) {
  const staff = await requireAdmissionsStaff(request, env, tools);
  const record = await openApplication(env, tools, id);
  mustBeOpen(record);
  if (!record.letter || record.letter.status === 'sent') {
    throw new HttpError(409, 'Save the letter first.');
  }
  const submittedAt = new Date();
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    letter: { ...record.letter, status: 'awaiting_review', submittedBy: staff.uid, submittedAt },
  });
  // A class with auto-confirm needs no Bursar, so nobody is told. A letter
  // sent back after a class change is a new submission and is announced again.
  // The letter is saved; a failed notice is only logged.
  const setup = await classSetup(env, tools, record.letter.track);
  if (!setup.autoConfirm) {
    await notify(env, tools, 'bursar', `admletter_${id}_${submittedAt.getTime()}`, record, id,
      'Admission letter to confirm',
      `${record.fullName} (${record.reference}): the letter for ${record.letter.className} ` +
        'is waiting for your confirmation.');
  }
  return json({ status: 'awaiting_review' });
}

/** The Bursar confirms the letter against the class values as they are now. */
