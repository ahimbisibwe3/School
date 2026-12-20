// Staff devices and personal access codes: wrong-code lockout.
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

const MAX_FAILURES = 5;
const LOCK_MINUTES = 15;

// Wrong attempts are counted per account and per device. Five failures lock
// that account or that device for 15 minutes.
export const attemptKeys = (uid, deviceKey) => [`uid_${uid}`, `dev_${deviceKey}`];

export async function assertNotLocked(env, tools, keys) {
  for (const key of keys) {
    const record = await tools.read(env, `access_attempts/${key}`);
    const until = record?.lockedUntil ? Date.parse(record.lockedUntil) : 0;
    if (until > Date.now()) {
      throw new HttpError(429, 'Too many wrong codes. Try again in 15 minutes.');
    }
  }
}

export async function recordFailure(env, tools, keys) {
  for (const key of keys) {
    const path = `access_attempts/${key}`;
    const record = await tools.read(env, path);
    const lockExpired = record?.lockedUntil && Date.parse(record.lockedUntil) <= Date.now();
    const failures = (lockExpired ? 0 : Number(record?.failures) || 0) + 1;
    const data = { failures, updatedAt: new Date() };
    if (failures >= MAX_FAILURES) {
      data.failures = 0;
      data.lockedUntil = new Date(Date.now() + LOCK_MINUTES * 60 * 1000);
    }
    await tools.writeDocument(env, path, data);
  }
}

export async function clearFailures(env, tools, keys) {
  for (const key of keys) await tools.deleteDocument(env, `access_attempts/${key}`);
}
