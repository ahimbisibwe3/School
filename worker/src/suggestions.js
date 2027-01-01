// The suggestion box: a student or parent/guardian writes to the Registrar,
// the Principal, the Deputy or a tutor of the student's class.
//
//   GET  /suggestions/recipients      who the signed-in person may write to
//   POST /suggestions                 {toUid, subject, body}
//   GET  /suggestions                 the person's own, with replies
//   POST /suggestions/{id}/reply      the person adds a message
//   POST /suggestions/{id}/withdraw   the person withdraws it
//   POST /suggestions/{id}/seen       the person has read the replies
//   POST /suggestions/{id}/staff-reply   the recipient answers
//   POST /suggestions/{id}/status        the recipient marks it seen/resolved
//
// Only this Worker writes suggestions; the app reads the recipient's side
// from Firestore under rules that allow only the chosen recipient. Directors,
// the Bursar and every other position can be neither chosen nor read them.

export { DAILY_SUGGESTIONS, DAILY_FOLLOW_UPS, complainant } from './suggestions_common.js';
export { allowedRecipients, suggestionRecipients, canHandle } from './suggestions_recipients.js';
export { sendSuggestion, mySuggestions } from './suggestions_student.js';
export { complainantAct } from './suggestions_act.js';
export { staffReply, setStatus } from './suggestions_staff.js';
