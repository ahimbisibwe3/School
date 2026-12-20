// The application fee, paid by hand: the applicant sends mobile money (or pays
// at the school) and the Bursar confirms it arrived. Nothing the applicant
// sends can mark a payment as received; a payment provider's confirmation
// would later go through markPaid, like the Bursar's.
//
//   GET  /admissions/payment-details                   the fee and where to pay
//   PUT  /admissions/payment-details    {methods}      Bursar
//   POST /admissions/payment  {reference, phone, method, payerPhone,
//                              transactionId}          send or correct it
//   GET  /admissions/payments                          Bursar and assistants
//   POST /admissions/applications/{id}/payment
//        {decision: confirm|reject|cash, transactionId, reason}      Bursar
//        "cash" records money paid at the school instead.
//
// paymentStatus: unpaid (paying at the school), awaiting, confirmed, rejected.
// admission_transactions/{method}_{id} stops one transaction being used twice.

import { HttpError } from './common.js';
import { activeWith, tell } from './approval_events.js';
import { json, staffCaller } from './admissions_common.js';
import { hasProof } from './admissions_files.js';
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

export async function sendPayment(env, tools, { id, record }, given) {
  if (record.paymentStatus === 'confirmed') {
    throw new HttpError(409, 'Your payment is already confirmed.');
  }
  const payment = paymentFrom(given);
  // The screenshot comes first, so an ID is never held for a payment with none.
  if (!(await hasProof(env, id))) {
    throw new HttpError(409, 'Attach a screenshot of your payment message first.');
  }
  await reservePayment(env, tools, id, payment);
  const old = record.payment;
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    payment, paymentStatus: 'awaiting', paymentReason: '',
  });
  if (old?.transactionId && transactionPath(old) !== transactionPath(payment)) {
    await tools.deleteDocument(env, transactionPath(old));
  }
  await tellBursars(env, tools, id, { ...record, payment });
  return json({ paymentStatus: 'awaiting' });
}

export { decidePayment, proofFile, receiptFor } from './admissions_receipts.js';
export { paymentDetails, payments, savePaymentDetails } from './admissions_payment_details.js';
