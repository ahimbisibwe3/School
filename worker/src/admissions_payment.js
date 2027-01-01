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
import { json } from './admissions_common.js';
import { hasProof } from './admissions_files.js';
import { paymentFrom, reservePayment, tellBursars, transactionPath } from './admissions_payment_common.js';
export { APPLICATION_FEE, NETWORKS, requireBursar, paymentFrom, transactionPath, reservePayment, notify, tellBursars } from './admissions_payment_common.js';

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
