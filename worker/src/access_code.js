// Staff devices and personal access codes: access codes.
//
// Collections, written and read by this Worker only (the default-deny rule
// blocks apps):
//   access_codes/{uid}              keyed hash of the code, confirmed flag
//   staff_devices/{uid}_{deviceKey} one remembered device
//   access_attempts/{key}           failed code attempts and lockout
//
// Secret: ACCESS_CODE_KEY (`wrangler secret put ACCESS_CODE_KEY`). It keys
// every hash, so a leaked database alone cannot be used to guess codes or
// recognise devices.

import { HttpError } from './common.js';
import { keyedHash, newCode, signedInAccount } from './device_common.js';

// "Change code" needs the password or Google again, this recently.
const REAUTH_SECONDS = 300;

// Replaces the person's code. Returns the new code, shown once and never
// stored in the clear.
export async function issueCode(env, tools, uid, issuedBy) {
  const code = newCode();
  await tools.writeDocument(env, `access_codes/${uid}`, {
    hash: await keyedHash(env, 'code', code),
    confirmed: false,
    issuedBy,
    issuedAt: new Date(),
  });
  return code;
}

// GET /access-code (signed in): does the person have a code, and have they
// confirmed saving it? The app keeps asking until they have.
export async function accessCodeStatus(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  const stored = await tools.read(env, `access_codes/${account.uid}`);
  return Response.json({ exists: Boolean(stored?.hash), confirmed: stored?.confirmed === true });
}

// POST /access-code (signed in): the first code, or a change of code. The
// first code, and a replacement for a code the person never confirmed saving
// (nobody has seen it), need no password check; changing a confirmed code
// needs the password or Google to have been entered in the last five minutes.
export async function createOrChangeCode(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  const stored = await tools.read(env, `access_codes/${account.uid}`);
  if (stored?.hash && stored.confirmed === true) {
    const authTime = Number(account.claims.auth_time) || 0;
    if (Math.floor(Date.now() / 1000) - authTime > REAUTH_SECONDS) {
      throw new HttpError(403, 'Enter your password again to change your access code.');
    }
  }
  const code = await issueCode(env, tools, account.uid, account.uid);
  return Response.json({ code });
}

// POST /access-code/confirm (signed in): the person has saved their code.
export async function confirmCode(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  const stored = await tools.read(env, `access_codes/${account.uid}`);
  if (!stored?.hash) throw new HttpError(404, 'You have no access code yet.');
  await tools.writeDocument(env, `access_codes/${account.uid}`, {
    hash: stored.hash,
    confirmed: true,
    issuedBy: stored.issuedBy || account.uid,
    issuedAt: stored.issuedAt ? new Date(stored.issuedAt) : new Date(),
  });
  return Response.json({ confirmed: true });
}
