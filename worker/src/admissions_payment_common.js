// Part of admissions_payment.js: split out so each file stays short. admissions_payment.js re-exports it.
import { HttpError } from './common.js';
import { activeWith, tell } from './approval_events.js';
import { staffCaller } from './admissions_common.js';
import { phone } from './admissions_form.js';

export const APPLICATION_FEE = 50000; // UGX

export const NETWORKS = ['mtn', 'airtel'];

export const requireBursar = (request, env, tools) => staffCaller(
  request, env, tools, (s) => s.role === 'bursar',
  'Only the Bursar can do this.');

/** The applicant's claim: {method} and, for mobile money, what to check. */

export function paymentFrom(value, { atSchool = false } = {}) {
  if (atSchool && value?.method === 'school') return { method: 'school' };
  if (!NETWORKS.includes(value?.method)) {
    throw new HttpError(400, 'Choose how you paid.');
  }
  const transactionId = typeof value.transactionId === 'string'
    ? value.transactionId.replace(/\s/g, '').toUpperCase() : '';
  if (!/^[A-Z0-9][A-Z0-9.-]{5,39}$/.test(transactionId)) {
    throw new HttpError(400, 'Enter the transaction ID from your payment message.');
  }
  return {
    method: value.method,
    payerPhone: phone(value.payerPhone, 'paying phone number'),
    transactionId,
  };
}

export const transactionPath = (p) => `admission_transactions/${p.method}_${p.transactionId}`;

export async function reservePayment(env, tools, id, payment) {
  if (payment.method === 'school') return;
  const [collection, key] = transactionPath(payment).split('/');
  if (await tools.createDocument(env, collection, key, { applicationId: id })) return;
  if ((await tools.read(env, transactionPath(payment)))?.applicationId === id) return;
  throw new HttpError(409,
    'That transaction ID has already been used. Check it or contact the school.');
}

// The record is already saved, so a failed notice is only logged.
export async function notify(env, tools, role, noticeId, record, id, title, text) {
  try {
    await tell(env, tools, await activeWith(env, tools, [role]), (person) => ({
      id: `${noticeId}_${person.id}`,
      kind: 'admission_application',
      title,
      body: text,
      fromUid: 'system',
      fromName: record.fullName,
      ref: { type: 'admission_application', id },
    }));
  } catch (error) {
    console.error('Admission notice failed', error.message);
  }
}

export const tellBursars = (env, tools, id, record) => notify(
  env, tools, 'bursar', `admpay_${id}_${record.payment.transactionId}`, record, id,
  'Application fee to confirm',
  `${record.fullName} (${record.reference}) says they paid by ` +
    `${record.payment.method.toUpperCase()}, ID ${record.payment.transactionId}.`);
