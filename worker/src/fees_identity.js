// Who is asking, shared by the fee lookup and the circular: a signed-in
// student, or that student's guardian (a read-only session). No payment code
// and no guardian questions: the account is the proof. The admission number
// comes from the account, never from the request. Counts the lookup against
// the daily quota and returns the student's payment code with the fee records.

import { HttpError } from './common.js';
import { query } from './service_account.js';
import { accountStudent } from './student_session.js';
import { spend } from './fees_quota.js';

export async function identify(request, env, denied = 'You do not have access to these fees.') {
  const auth = request.headers.get('Authorization') || '';
  if (!auth.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  const { admissionNumber, admissionKey } = await accountStudent(env, auth.slice(7), denied);

  // Counted before anything is read.
  await spend(env, admissionKey);
  const records = await query(env, '', {
    from: [{ collectionId: 'student_fees' }],
    where: { fieldFilter: {
      field: { fieldPath: 'admissionNumber' }, op: 'EQUAL', value: { stringValue: admissionNumber },
    } },
  });
  const code = String(records.find((r) => r.paymentNumber)?.paymentNumber ?? '');
  return { code, records };
}
