import { HttpError } from './common.js';

const MAX_BODY_BYTES = 5000;

const ALLOWED_STAFF_ROLES = new Set([
  'principal',
  'deputyPrincipal',
  'registrar',
  'bursar',
]);
// Staff with a position (a nurse, a sports master, a chaplain...) may send a
// message, but only to the office: the Principal, the Deputy, the Registrar
// and the Bursar. They cannot write to tutors or to each other.
export const OFFICE_ROLES = ALLOWED_STAFF_ROLES;
const OFFICE_ONLY_ROLES = new Set(['staffMember']);
// A Registrar or Bursar assistant writes as freely as the senior: replying to
// a colleague needs nobody's approval.
const ASSISTANT_ROLES = ['registrarAssistant', 'bursarAssistant'];
const isAssistant = (staff) => Array.isArray(staff.roles) &&
  staff.roles.some((r) => ASSISTANT_ROLES.includes(r));

export const TOKEN_PATTERN = /^[\x21-\x7e]{20,4096}$/;

export const REQUEST_ID_PATTERN = /^[A-Za-z0-9_-]{16,80}$/;

export async function jsonBody(request) {
  const text = await request.text();
  if (text.length > MAX_BODY_BYTES) throw new HttpError(413, 'Request is too large.');
  try {
    return JSON.parse(text);
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
}

export function bearerToken(request) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) {
    throw new HttpError(401, 'Sign in to use notifications.');
  }
  return header.slice(7);
}

export async function activeAccount(env, uid, tools) {
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status === 'active') {
    return {
      uid,
      name: staff.name || 'Staff member',
      role: staff.role,
      type: 'staff',
      allowedToSend: ALLOWED_STAFF_ROLES.has(staff.role) ||
        OFFICE_ONLY_ROLES.has(staff.role),
      officeOnly: OFFICE_ONLY_ROLES.has(staff.role) && !isAssistant(staff),
    };
  }
  const tutor = await tools.read(env, `tutors/${uid}`);
  if (tutor?.status === 'active') {
    return {
      uid,
      name: tutor.name || 'Tutor',
      role: 'tutor',
      type: 'tutor',
      allowedToSend: true,
    };
  }
  return null;
}

export async function senderFor(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const sender = await activeAccount(env, uid, tools);
  if (!sender || !sender.allowedToSend) {
    throw new HttpError(403, 'Your account cannot send notifications.');
  }
  return sender;
}

async function recipients(env, tools) {
  const [staff, tutors] = await Promise.all([
    tools.query(env, '', { from: [{ collectionId: 'staff' }] }),
    tools.query(env, '', { from: [{ collectionId: 'tutors' }] }),
  ]);
  return [
    ...staff
      .filter((account) => account.status === 'active')
      .map((account) => ({
        uid: account.id,
        name: account.name || 'Staff member',
        role: account.position || account.role || 'staff',
        office: OFFICE_ROLES.has(account.role),
      })),
    ...tutors
      .filter((account) => account.status === 'active')
      .map((account) => ({
        uid: account.id, name: account.name || 'Tutor', role: 'tutor', office: false,
      })),
  ];
}

export async function notificationRecipients(request, env, tools) {
  const sender = await senderFor(request, env, tools);
  const all = await recipients(env, tools);
  return Response.json({
    recipients: all
      .filter((r) => r.uid !== sender.uid && (!sender.officeOnly || r.office))
      .map(({ office, ...r }) => r),
  });
}
