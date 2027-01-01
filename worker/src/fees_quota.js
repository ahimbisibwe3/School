// The daily fee lookup quota.

import { HttpError } from './common.js';
import { firestore } from './service_account.js';
import { DAILY_LOOKUPS, kampalaDay } from './fees_common.js';

// Atomic count, so parallel lookups can't beat the limit. `key` is the
// student's key, or `code_<CODE>` when the payment code names no student.
async function count(env, key, by) {
  const name = `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/fee_attempts/${key}_${kampalaDay()}`;
  const result = await firestore(env, ':commit', {
    method: 'POST',
    body: JSON.stringify({
      writes: [{
        transform: {
          document: name,
          fieldTransforms: [{ fieldPath: 'lookups', increment: { integerValue: String(by) } }],
        },
      }],
    }),
  });
  return Number(result.writeResults[0].transformResults[0].integerValue);
}

// Takes one of the student's lookups for today. Every lookup counts, whether
// it matches or not, and none is given back.
export async function spend(env, key) {
  if ((await count(env, key, 1)) > DAILY_LOOKUPS) {
    throw new HttpError(429,
      `The ${DAILY_LOOKUPS} fee checks for today have been used. Try again tomorrow or see the Bursar.`);
  }
}
