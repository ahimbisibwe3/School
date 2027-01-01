// Part of admissions_letter.js: split out so each file stays short. admissions_letter.js re-exports it.
import { HttpError } from './common.js';
import { json, requireAdmissionsStaff } from './admissions_common.js';
import { requireBursar } from './admissions_payment.js';
import { classSetup, mustBeOpen, openApplication, setupKey } from './admissions_letter_setup.js';

export async function confirmLetter(request, env, tools, id) {
  const bursar = await requireBursar(request, env, tools);
  const record = await openApplication(env, tools, id);
  mustBeOpen(record);
  if (record.letter?.status !== 'awaiting_review') {
    throw new HttpError(409, 'This letter is not waiting for review.');
  }
  const setup = await classSetup(env, tools, record.letter.track);
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    letter: {
      ...record.letter, status: 'confirmed', confirmedBy: bursar.uid, confirmedAt: new Date(),
      confirmedSetup: setupKey(setup),
    },
  });
  return json({ status: 'confirmed' });
}

/**
 * What the applicant is sent, with the class values as they are now, or a 409
 * if the letter is not cleared. A class with auto-confirm needs no Bursar.
 */

export async function clearedOffer(env, tools, record) {
  const letter = record.letter;
  if (!['awaiting_review', 'confirmed'].includes(letter.status)) {
    throw new HttpError(409, 'Submit the letter for review first.');
  }
  const setup = await classSetup(env, tools, letter.track);
  if (!setup.autoConfirm) {
    if (letter.status !== 'confirmed') {
      throw new HttpError(409, 'The Bursar must confirm this letter first.');
    }
    if (letter.confirmedSetup !== setupKey(setup)) {
      throw new HttpError(409, 'The Bursar changed this class after confirming. Confirm the letter again.');
    }
  }
  return {
    offer: {
      semester: letter.semester,
      className: letter.className,
      startDate: letter.startDate,
      subjects: letter.subjects,
      requirements: [...setup.requirements, ...setup.newStudentItems]
        .map((r) => `${r.name}, ${r.quantity}`).join('\n'),
      requirementItems: [...setup.requirements, ...setup.newStudentItems],
      tuition: { total: setup.tuition, lines: setup.lines },
      schoolInfo: letter.schoolInfo,
    },
    autoConfirm: setup.autoConfirm,
  };
}

/**
 * Whether the letter may be sent now, so the app can check before it creates
 * the student's record. A 409 says why not; nothing is changed.
 */

export async function letterReady(request, env, tools, id) {
  await requireAdmissionsStaff(request, env, tools);
  const record = await openApplication(env, tools, id);
  mustBeOpen(record);
  if (!record.letter) throw new HttpError(409, 'Save the letter and submit it for review first.');
  await clearedOffer(env, tools, record);
  return json({ ready: true });
}

/** The Bursar's office: letters waiting for review, with the class values they would carry. */
