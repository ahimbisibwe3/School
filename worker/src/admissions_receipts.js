import { HttpError } from './common.js';
import { body, holds, json, staffCaller } from './admissions_common.js';
import { removeFile, sendFile } from './admissions_files.js';
import { APPLICATION_FEE, notify, requireBursar, transactionPath } from './admissions_payment.js';

// Only a confirmed payment has a receipt.
export function receiptFor(record) {
  if (record.paymentStatus !== 'confirmed') return null;
  return {
    reference: record.reference,
    fullName: record.fullName,
    amount: record.amountPaid,
    method: record.payment.method,
    transactionId: record.payment.transactionId ?? '',
    confirmedAt: record.paymentDecidedAt,
  };
}

async function markPaid(env, tools, id, record, by) {
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    paymentStatus: 'confirmed',
    paymentReason: '',
    amountPaid: APPLICATION_FEE,
    paymentDecidedBy: by,
    paymentDecidedAt: new Date(),
  });
  await notify(env, tools, 'registrar', `admpaid_${id}`, record, id,
    'Application fee confirmed',
    `${record.fullName} (${record.reference}) has paid the application fee.`);
}

export async function decidePayment(request, env, tools, id) {
  const bursar = await requireBursar(request, env, tools);
  const given = await body(request);
  if (!['confirm', 'reject', 'cash'].includes(given.decision)) {
    throw new HttpError(400, 'Choose to confirm or reject.');
  }
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  if (record.paymentStatus === 'confirmed') {
    throw new HttpError(409, 'This payment is already confirmed.');
  }
  if (given.decision === 'cash') {
    await tools.mergeDocument(env, `admission_applications/${id}`,
      { payment: { method: 'school' } });
    if (record.paymentStatus === 'awaiting') {
      await tools.deleteDocument(env, transactionPath(record.payment));
    }
    await markPaid(env, tools, id, record, bursar.uid);
    return json({ paymentStatus: 'confirmed' });
  }
  // The applicant may have corrected it since the Bursar's list was loaded.
  if ((given.transactionId ?? '') !== (record.payment.transactionId ?? '')) {
    throw new HttpError(409, 'The payment details changed. Refresh the list.');
  }
  if (given.decision === 'confirm') {
    // A rejected one must be sent again first, so its ID is reserved.
    if (record.paymentStatus === 'rejected') {
      throw new HttpError(409, 'The applicant must send the payment again.');
    }
    await markPaid(env, tools, id, record, bursar.uid);
    return json({ paymentStatus: 'confirmed' });
  }
  if (record.paymentStatus !== 'awaiting') {
    throw new HttpError(409, 'There is no payment waiting to be checked.');
  }
  const reason = typeof given.reason === 'string' ? given.reason.trim() : '';
  if (reason.length < 2 || reason.length > 200) {
    throw new HttpError(400, 'Give a short reason (2 to 200 characters).');
  }
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    paymentStatus: 'rejected',
    paymentReason: reason,
    paymentDecidedBy: bursar.uid,
    paymentDecidedAt: new Date(),
  });
  await tools.deleteDocument(env, transactionPath(record.payment));
  // The refused screenshot goes; the applicant must send a new one.
  await removeFile(env, id, 'payment');
  return json({ paymentStatus: 'rejected' });
}

/** The payment screenshot, for the Bursar's and the Registrar's offices. */
export async function proofFile(request, env, tools, id) {
  await staffCaller(request, env, tools,
    (s) => s.role === 'bursar' || s.role === 'registrar' ||
      holds(s, 'bursarAssistant') || holds(s, 'registrarAssistant'),
    'Only the Bursar’s or Registrar’s office can see payment screenshots.');
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  return sendFile(env, id, 'payment');
}
