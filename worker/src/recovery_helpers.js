import { HttpError } from './common.js';
import { signedInAccount } from './devices.js';

// The daily cron (wrangler.toml, third entry) that runs the cleanup; index.js
// uses it to tell the daily runs apart.
export const ACCESS_CLEANUP_CRON = '20 3 * * *';

const MAX_BODY_BYTES = 500;

// Firebase uids are 28 characters; allow some slack but never a path.
const UID_PATTERN = /^[A-Za-z0-9_-]{6,128}$/;

export const DEVICE_ROWS = 1000;

const SENIOR_ROLES = new Set(['principal', 'deputyPrincipal']);

export async function targetFrom(request) {
  const text = await request.text();
  if (text.length > MAX_BODY_BYTES) throw new HttpError(413, 'Request is too large.');
  let uid;
  try {
    uid = JSON.parse(text)?.uid;
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
  if (typeof uid !== 'string' || !UID_PATTERN.test(uid)) {
    throw new HttpError(400, 'Invalid request.');
  }
  return uid;
}

// The person's record, active or not: staff first, then tutors.
export async function findAccount(env, uid, tools) {
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff) {
    return {
      uid,
      type: 'staff',
      role: staff.role,
      leading: staff.leading === true,
      status: staff.status,
    };
  }
  const tutor = await tools.read(env, `tutors/${uid}`);
  if (tutor) return { uid, type: 'tutor', role: 'tutor', leading: false, status: tutor.status };
  return null;
}

// Throws unless `caller` may issue or cancel for `target`.
export function assertSeniorOver(caller, target) {
  const denied = new HttpError(403, 'You cannot manage this person\'s access code.');
  if (caller.type !== 'staff') throw denied;
  if (caller.uid === target.uid) throw denied;
  const callerIsLeading = caller.role === 'director' && caller.leading === true;
  if (target.type === 'staff' && target.role === 'director') {
    // The Leading Director is covered by nobody here; other Directors by them.
    if (target.leading || !callerIsLeading) throw denied;
    return;
  }
  if (target.type === 'staff' && target.role === 'principal') {
    if (!callerIsLeading) throw denied;
    return;
  }
  if (!SENIOR_ROLES.has(caller.role)) throw denied;
}

export async function senior(request, env, tools) {
  const caller = await signedInAccount(request, env, tools);
  // signedInAccount does not carry "leading", so read it for Directors.
  const record = caller.type === 'staff' ? await tools.read(env, `staff/${caller.uid}`) : null;
  return { ...caller, leading: record?.leading === true };
}

const randomId = () => crypto.randomUUID().replace(/-/g, '');

export async function record(env, tools, entry) {
  await tools.writeDocument(env, `access_code_log/${randomId()}`, {
    ...entry,
    at: new Date(),
  });
}
