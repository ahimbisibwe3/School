// Part of admissions_decision.js: split out so each file stays short. admissions_decision.js re-exports it.

// Where an application stands with the school. "Admitted" is not stored here:
// it is the admittedNumber the Registrar records when the student record exists.
export const STAGES = ['new', 'contacted', 'rejected'];

// Rejected applications are kept this long, then removed with their files.
export const REJECTED_DAYS = 365;

export const REJECTED_PER_RUN = 10;

export const REASON_MIN = 3;

export const REASON_MAX = 200;

/** What the applicant and the Registrar's list call the stage. */

export const stageOf = (record) =>
  record.admittedNumber ? 'admitted' : STAGES.includes(record.stage) ? record.stage : 'new';

/**
 * The Registrar's office marks a submitted application New, Contacted or
 * Rejected. A rejection needs a reason, which the applicant sees; it can be
 * reopened. Once admitted, the decision is final.
 */
