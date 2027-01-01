import { activeTutor, holdsTutorRole } from './tutor_record.js';
import { HttpError } from './common.js';
import { ALLOWED_STAFF_ROLES, OFFICE_ONLY_ROLES, OFFICE_ROLES, isAssistant } from './notification_roles.js';
export { OFFICE_ROLES } from './notification_roles.js';

const MAX_BODY_BYTES = 5000;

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
      // A tutor (a staff member holding the tutor role) sends to everyone, as
      // tutors always have.
      allowedToSend: ALLOWED_STAFF_ROLES.has(staff.role) ||
        OFFICE_ONLY_ROLES.has(staff.role) || holdsTutorRole(staff),
      officeOnly: OFFICE_ONLY_ROLES.has(staff.role) && !isAssistant(staff)
        && !holdsTutorRole(staff),
    };
  }
  const tutor = await activeTutor(env, tools, uid);
  if (tutor) {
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
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  return staff
    .filter((account) => account.status === 'active')
    .map((account) => ({
      uid: account.id,
      name: account.name || 'Staff member',
      role: account.position || account.role || 'staff',
      office: OFFICE_ROLES.has(account.role),
    }));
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
