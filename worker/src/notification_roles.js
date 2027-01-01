// Part of notification_recipients.js: split out so each file stays short. notification_recipients.js re-exports it.

export const ALLOWED_STAFF_ROLES = new Set([
  'principal',
  'deputyPrincipal',
  'registrar',
  'bursar',
]);

// Staff with a position (a nurse, a sports master, a chaplain...) may send a
// message, but only to the office: the Principal, the Deputy, the Registrar
// and the Bursar. They cannot write to tutors or to each other.
export const OFFICE_ROLES = ALLOWED_STAFF_ROLES;

export const OFFICE_ONLY_ROLES = new Set(['staffMember']);

// A Registrar or Bursar assistant writes as freely as the senior: replying to
// a colleague needs nobody's approval.
const ASSISTANT_ROLES = ['registrarAssistant', 'bursarAssistant'];

export const isAssistant = (staff) => Array.isArray(staff.roles) &&
  staff.roles.some((r) => ASSISTANT_ROLES.includes(r));
