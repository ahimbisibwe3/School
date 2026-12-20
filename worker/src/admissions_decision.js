// Interview results, the admission letter details, and telling the applicant.
//
// Applicants have no account. They follow their application with the
// reference and phone number, and can register their phone for a push through
// those same two details. The push never carries the result: the text is
// hidden and the details sit behind the reference and phone.

import { HttpError } from './common.js';
import { body, json, requireAdmissionsStaff } from './admissions_common.js';
import { removeAllFiles } from './admissions_files.js';
import { tellApplicant } from './admissions_applicant_text.js';

// Where an application stands with the school. "Admitted" is not stored here:
// it is the admittedNumber the Registrar records when the student record exists.
export const STAGES = ['new', 'contacted', 'rejected'];

// Rejected applications are kept this long, then removed with their files.
export const REJECTED_DAYS = 365;

const REJECTED_PER_RUN = 10;

const REASON_MIN = 3;

const REASON_MAX = 200;

/** What the applicant and the Registrar's list call the stage. */
export const stageOf = (record) =>
  record.admittedNumber ? 'admitted' : STAGES.includes(record.stage) ? record.stage : 'new';

/**
 * The Registrar's office marks a submitted application New, Contacted or
 * Rejected. A rejection needs a reason, which the applicant sees; it can be
 * reopened. Once admitted, the decision is final.
 */
export async function decide(request, env, tools, id) {
  const caller = await requireAdmissionsStaff(request, env, tools);
  const given = await body(request);
  if (!STAGES.includes(given.stage)) throw new HttpError(400, 'Choose New, Contacted or Rejected.');
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  if (record.admittedNumber) {
    throw new HttpError(409, `Already admitted as ${record.admittedNumber}.`);
  }
  const rejected = given.stage === 'rejected';
  const reason = typeof given.reason === 'string' ? given.reason.trim() : '';
  if (rejected && (reason.length < REASON_MIN || reason.length > REASON_MAX)) {
    throw new HttpError(400, `Give a reason of ${REASON_MIN} to ${REASON_MAX} letters.`);
  }
  const now = new Date();
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    stage: given.stage,
    stageBy: caller.uid,
    stageAt: now,
    // Only a rejection starts the clock for the yearly clean-up.
    rejectedAt: rejected ? now : null,
    rejectionReason: rejected ? reason : '',
    // Reopening lets the interview be recorded again.
    ...(!rejected && record.interview?.result === 'not_admitted' ? { interview: null } : {}),
  });
  if ((record.stage ?? 'new') !== given.stage) await tellApplicant(env, tools, id);
  return json({ stage: given.stage });
}

/** What the applicant is told about the decision. */
export const decisionFor = (record) => ({
  stage: stageOf(record),
  reason: stageOf(record) === 'rejected' ? record.rejectionReason ?? '' : '',
  admittedNumber: record.admittedNumber ?? '',
});

/**
 * Removes applications rejected more than a year ago, with their files. The
 * record of each transaction ID is kept, so an old payment cannot be reused.
 */
export async function cleanRejectedApplications(env, tools) {
  const cutoff = new Date(Date.now() - REJECTED_DAYS * 24 * 3600 * 1000);
  const old = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'rejectedAt' }, op: 'LESS_THAN',
        value: { timestampValue: cutoff.toISOString() },
      },
    },
    limit: REJECTED_PER_RUN,
  });
  let removed = 0;
  for (const row of old) {
    // Never an admitted one, whatever its dates say.
    if (row.admittedNumber || row.stage !== 'rejected') continue;
    await removeAllFiles(env, row.id);
    await tools.deleteDocument(env, `admission_applications/${row.id}`);
    removed++;
  }
  return removed;
}

// ---------------------------------------------------------------- Interview
export const DEVICES_PER_APPLICATION = 5;

export { offerFrom, tellApplicant } from './admissions_applicant_text.js';
export { offerTemplate, recordInterview, registerApplicantDevice, saveOfferTemplate } from './admissions_interview.js';
