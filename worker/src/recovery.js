// Recovery of access codes (DEVICE_ACCESS_PLAN.md, phase 4): a senior issues a
// code for someone who lost their phone or code, an account that is suspended
// or terminated loses its code and devices, and every issue is recorded.
//
// Who may issue or cancel for whom:
//   staff (Deputy, Registrar, Bursar and the rest) and tutors: Principal or Deputy
//   the Principal: the Leading Director
//   other Directors: the Leading Director (the plan is silent; the Leading
//     Director already manages them)
//   the Leading Director: nobody here (whoever manages the Firebase project)
//
// Written by this Worker only, so the default-deny rule blocks apps:
//   access_code_log/{id}   who issued or cancelled, for whom, and when
// The log is never edited and never read back by apps.

import { HttpError } from './common.js';
import { issueCode } from './devices.js';
import { assertSeniorOver, findAccount, record, senior, targetFrom } from './recovery_helpers.js';

// Deletes the person's code, lockout counter and every remembered device.
// Returns how many devices went. Safe to repeat.
export async function removeAccess(env, tools, uid) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'staff_devices' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'uid' },
        op: 'EQUAL',
        value: { stringValue: uid },
      },
    },
    limit: 100,
  });
  for (const row of rows) await tools.deleteDocument(env, `staff_devices/${row.id}`);
  await tools.deleteDocument(env, `access_codes/${uid}`);
  await tools.deleteDocument(env, `access_attempts/uid_${uid}`);
  return rows.length;
}

// POST /access-code/issue (signed in, senior): a new code for someone else,
// shown once to the issuer to hand over. The person's old code stops working
// at once. They are asked to save the new one at their next sign-in, and
// using it on a new phone replaces it again.
export async function issueCodeForOther(request, env, tools) {
  const caller = await senior(request, env, tools);
  const uid = await targetFrom(request);
  const target = await findAccount(env, uid, tools);
  if (!target) throw new HttpError(404, 'Person not found.');
  assertSeniorOver(caller, target);
  // A code is a secret handed over in person, so it cannot wait in the
  // Approvals queue: with Auto-verify off, only the Principal issues it.
  if (caller.role === 'deputyPrincipal') {
    const switches = await tools.read(env, 'settings/autoVerify');
    if (switches?.principal === false) {
      throw new HttpError(403, 'Ask the Principal to issue this code.');
    }
  }
  if (target.status !== 'active') {
    throw new HttpError(409, 'Only active accounts can have an access code.');
  }
  const code = await issueCode(env, tools, uid, caller.uid);
  await record(env, tools, { kind: 'issued', forUid: uid, byUid: caller.uid });
  return Response.json({ code });
}

// POST /access-code/cancel (signed in, senior): removes the code and devices
// of an account that is suspended or terminated. An active account is
// refused, so this cannot be used to lock out a working person.
export async function cancelAccess(request, env, tools) {
  const caller = await senior(request, env, tools);
  const uid = await targetFrom(request);
  const target = await findAccount(env, uid, tools);
  if (!target) throw new HttpError(404, 'Person not found.');
  assertSeniorOver(caller, target);
  if (target.status === 'active') {
    throw new HttpError(409, 'This account is still active.');
  }
  const devices = await removeAccess(env, tools, uid);
  await record(env, tools, { kind: 'cancelled', forUid: uid, byUid: caller.uid, devices });
  return Response.json({ cancelled: true, devices });
}

export { ACCESS_CLEANUP_CRON } from './recovery_helpers.js';
export { runAccessCleanup } from './recovery_cleanup_job.js';
