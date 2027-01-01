import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { UNLINK_ROLES, cleanNumber, json, signedIn, admissionKey } from './student_account.js';

// ---------------------------------------------------------------- Sign-out

// The app calls this as the student signs out; it clears any leftover session claim.
export async function endSession(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  await tools.setPinClaim(env, sub, 0);
  return json({ ok: true });
}

// ---------------------------------------------------------------- Unlink

export async function requireLinkAdmin(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const staff = await tools.read(env, `staff/${sub}`);
  if (staff?.status !== 'active' || !UNLINK_ROLES.includes(staff.role)) {
    throw new HttpError(403, 'Only the Registrar or the Principal level can do this.');
  }
  return sub;
}

/**
 * Sending a first link: the Registrar, the Principal level, or a Registrar
 * assistant. Reset, block and unlink stay with requireLinkAdmin.
 */
export async function requireLinkSender(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const staff = await tools.read(env, `staff/${sub}`);
  const assistant = staff?.role === 'staffMember' && (staff.roles ?? []).includes('registrarAssistant');
  if (staff?.status !== 'active' || !(UNLINK_ROLES.includes(staff.role) || assistant)) {
    throw new HttpError(403, 'Only the Registrar’s office or the Principal level can send a link.');
  }
  return { sub, senior: !assistant };
}

export async function unlink(request, env, tools) {
  const sub = await requireLinkAdmin(request, env, tools);
  const body = await jsonBody(request);
  const number = cleanNumber(body.admissionNumber);
  if (!number) throw new HttpError(400, 'Enter the admission number.');
  const key = admissionKey(number);
  const owner = await tools.read(env, `student_link_owners/${key}`);
  if (!owner?.uid) throw new HttpError(404, 'That admission number is not linked.');
  // After a re-entry the link may point at a newer number: free that too.
  const link = await tools.read(env, `student_links/${owner.uid}`);
  if (link?.admissionKey && link.admissionKey !== key) {
    await tools.deleteDocument(env, `student_link_owners/${link.admissionKey}`);
  }
  // A wrong claimant's photo must not stay on the record.
  for (const used of new Set([key, link?.admissionKey ?? key])) {
    await tools.deleteDocument(env, `student_profiles/${used}`);
  }
  await tools.deleteDocument(env, `student_links/${owner.uid}`);
  await tools.deleteDocument(env, `student_pins/${owner.uid}`);
  // The sign-in stays, so an old request to delete it must not.
  await tools.deleteDocument(env, `student_deletions/${owner.uid}`);
  await tools.deleteDocument(env, `student_link_owners/${key}`);
  await tools.setPinClaim(env, owner.uid, 0);
  console.log(`student unlinked ${key} by ${sub}`);
  return json({ unlinked: true });
}
