// A device and an account are either staff (tutors included) or student, from
// their first sign-up or sign-in, verified or not. Neither can then be used as
// the other until an admin resets the device.
//
//   POST /account/kind/check  {deviceId, kind}   before creating an account
//   POST /account/kind        {deviceId, kind}   signed in: record both
//   POST /account/kind/reset  {deviceCode}       Director, Principal, Deputy;
//                                                Registrar for students only
//
// Collections, written and read by this Worker (rules only look at
// account_kinds; apps cannot read or write either):
//   account_kinds/{uid}      kind
//   device_kinds/{deviceKey} kind, code (shown to the admin), uids

import { HttpError } from './common.js';
import { deviceIdFrom, jsonBody, keyedHash } from './device_common.js';

const KINDS = ['staff', 'student'];

export const ANY_DEVICE = ['director', 'principal', 'deputyPrincipal'];

export const deviceCode = (deviceKey) => deviceKey.slice(0, 8).toUpperCase();

const blockedDevice = (kind, code) => new HttpError(403,
  `This device is registered for ${kind === 'staff' ? 'staff' : 'a student'}. ` +
  `To change it, give an administrator this device code: ${code}`);

const blockedAccount = (kind) => new HttpError(403,
  `This account is a ${kind} account and cannot be used here. ` +
  'Contact an administrator if this is a mistake.');

// What an account already is: its records decide first, then what was
// recorded at sign-up. Null for a new account.
export async function accountKind(env, tools, uid) {
  for (const path of [`staff/${uid}`, `tutors/${uid}`, `staff_applications/${uid}`]) {
    if (await tools.read(env, path)) return 'staff';
  }
  if (await tools.read(env, `student_links/${uid}`)) return 'student';
  if ((await tools.read(env, `student_claims/${uid}`))?.status === 'pending') return 'student';
  return (await tools.read(env, `account_kinds/${uid}`))?.kind ?? null;
}

export const byDeviceKey = (deviceKey) => ({
  from: [{ collectionId: 'staff_devices' }],
  where: {
    fieldFilter: {
      field: { fieldPath: 'deviceKey' }, op: 'EQUAL', value: { stringValue: deviceKey },
    },
  },
  limit: 50,
});

// What the device already is. A remembered staff device counts as staff.
async function deviceRecord(env, tools, deviceKey) {
  const record = await tools.read(env, `device_kinds/${deviceKey}`);
  if (record) return record;
  const staff = await tools.query(env, '', byDeviceKey(deviceKey));
  return staff.length ? { kind: 'staff', uids: [] } : null;
}

async function readKind(request, env) {
  const body = await jsonBody(request);
  if (!KINDS.includes(body.kind)) throw new HttpError(400, 'Invalid request.');
  const deviceKey = await keyedHash(env, 'device', deviceIdFrom(body));
  return { kind: body.kind, deviceKey };
}

export async function signedInUid(request, env, tools) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  return (await tools.verifyIdTokenClaims(header.slice(7), env.FIREBASE_PROJECT_ID)).sub;
}

export async function checkKind(request, env, tools) {
  const { kind, deviceKey } = await readKind(request, env);
  const device = await deviceRecord(env, tools, deviceKey);
  if (device && device.kind !== kind) throw blockedDevice(device.kind, deviceCode(deviceKey));
  return Response.json({ allowed: true });
}

export async function recordKind(request, env, tools) {
  const uid = await signedInUid(request, env, tools);
  const { kind, deviceKey } = await readKind(request, env);
  const device = await deviceRecord(env, tools, deviceKey);
  if (device && device.kind !== kind) throw blockedDevice(device.kind, deviceCode(deviceKey));
  const account = await accountKind(env, tools, uid);
  if (account && account !== kind) throw blockedAccount(account);

  await tools.writeDocument(env, `account_kinds/${uid}`, { kind, setAt: new Date() });
  const uids = [...new Set([...(device?.uids ?? []), uid])].slice(-50);
  await tools.writeDocument(env, `device_kinds/${deviceKey}`, {
    kind, code: deviceCode(deviceKey), uids, setAt: new Date(),
  });
  return Response.json({ kind });
}

export { resetDevice } from './account_kind_reset_device.js';
