// Staff devices and personal access codes: device status and registration.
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
import {
  cleanCode,
  deviceIdFrom,
  jsonBody,
  keyedHash,
  registrationClosed,
  sameHash,
  signedInAccount,
  validCode,
} from './device_common.js';
import { assertNotLocked, attemptKeys, clearFailures, recordFailure } from './device_lockout.js';
import { issueCode } from './access_code.js';

const PLATFORMS = new Set(['android', 'ios', 'windows', 'web', 'macos']);

// POST /device/status (no sign-in): is this device recognised?
export async function deviceStatus(request, env, tools) {
  const deviceKey = await keyedHash(env, 'device', deviceIdFrom(await jsonBody(request)));
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'staff_devices' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'deviceKey' },
        op: 'EQUAL',
        value: { stringValue: deviceKey },
      },
    },
    limit: 1,
  });
  return Response.json({ recognised: rows.length > 0 });
}

// POST /device/register (signed in). Open registration: the device is
// remembered. Closed: the person's access code is needed. A code that is
// used dies at once and a new one is returned, to be shown and saved.
export async function registerDevice(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  const body = await jsonBody(request);
  const deviceKey = await keyedHash(env, 'device', deviceIdFrom(body));
  const platform = body.platform;
  if (!PLATFORMS.has(platform)) throw new HttpError(400, 'Invalid device.');
  const name = typeof body.name === 'string' ? body.name.trim().slice(0, 60) : '';

  const kind = (await tools.read(env, `device_kinds/${deviceKey}`))?.kind;
  if (kind === 'student') {
    throw new HttpError(403, 'This device is registered for a student.');
  }

  const path = `staff_devices/${account.uid}_${deviceKey}`;
  const existing = await tools.read(env, path);
  let newCodeValue = null;

  if (!existing && await registrationClosed(env, tools)) {
    const keys = attemptKeys(account.uid, deviceKey);
    await assertNotLocked(env, tools, keys);
    const code = cleanCode(body.code);
    const stored = await tools.read(env, `access_codes/${account.uid}`);
    const ok = validCode(code) && stored?.hash &&
      sameHash(await keyedHash(env, 'code', code), stored.hash);
    if (!ok) {
      await recordFailure(env, tools, keys);
      throw new HttpError(403, 'That access code is not correct.');
    }
    await clearFailures(env, tools, keys);
    // The used code dies now; the replacement cannot be skipped.
    newCodeValue = await issueCode(env, tools, account.uid, account.uid);
  }

  await tools.writeDocument(env, path, {
    uid: account.uid,
    deviceKey,
    name: name || 'This device',
    platform,
    createdAt: existing?.createdAt ? new Date(existing.createdAt) : new Date(),
    lastSeenAt: new Date(),
  });
  return Response.json({ registered: true, ...(newCodeValue && { newCode: newCodeValue }) });
}
