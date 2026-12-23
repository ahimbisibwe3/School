import { HttpError } from './common.js';
import { applicantCopy } from './admissions_copy.js';
import { address, body, json, requireAdmissionsStaff } from './admissions_common.js';
import { receiptFor } from './admissions_payment.js';
import { countAttempt } from './student_account.js';
import { decisionFor } from './admissions_decision.js';
import { removeAllFiles, sendFile, storeFile } from './admissions_files.js';
import { DRAFTS_PER_RUN, DRAFT_HOURS, STATUS_LIMIT, UPLOAD_LIMIT } from './admissions_start.js';
import { findByReference } from './admissions_submit.js';

export async function status(request, env, tools) {
  const given = await body(request);
  await countAttempt(env, tools, `adm_st_${await address(request)}`, STATUS_LIMIT);
  const { id, record } = await findByReference(env, tools, given);
  return json({
    status: record.status,
    application: await applicantCopy(env, id, record),
    paymentStatus: record.paymentStatus,
    paymentReason: record.paymentStatus === 'rejected' ? record.paymentReason : '',
    intake: record.intake,
    programmes: record.programmes,
    receipt: receiptFor(record),
    ...decisionFor(record),
    interview: record.interview
      ? { result: record.interview.result, note: record.interview.note, date: record.interview.date }
      : null,
    // The admission number and letter only once admitted.
    admission: record.admittedNumber && record.offer
      ? { admissionNumber: record.admittedNumber, ...record.offer }
      : null,
  });
}

// The applicant's own passport photo, for the copy they print.
export async function myPhoto(request, env, tools) {
  const given = await body(request);
  await countAttempt(env, tools, `adm_st_${await address(request)}`, STATUS_LIMIT);
  const { id } = await findByReference(env, tools, given);
  return sendFile(env, id, 'photo');
}

export async function submitted(request, env, tools) {
  await requireAdmissionsStaff(request, env, tools);
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'submitted' },
      },
    },
    limit: 500,
  });
  return json({
    applications: rows
      .map(({ tokenHash, ...row }) => row)
      .sort((a, b) => String(b.submittedAt).localeCompare(String(a.submittedAt))),
  });
}

/** Removes applications started but not submitted within a day. */
export async function cleanDraftApplications(env, tools) {
  const cutoff = new Date(Date.now() - DRAFT_HOURS * 3600 * 1000);
  const drafts = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'draftSince' }, op: 'LESS_THAN',
        value: { timestampValue: cutoff.toISOString() },
      },
    },
    limit: DRAFTS_PER_RUN,
  });
  for (const draft of drafts) {
    await removeAllFiles(env, draft.id);
    await tools.deleteDocument(env, `admission_applications/${draft.id}`);
  }
  return drafts.length;
}

// A new screenshot after the first was refused. Found by reference and phone,
// like the payment itself; a confirmed payment needs none.
export async function resendProof(request, env, tools) {
  await countAttempt(env, tools, `adm_st_${await address(request)}`, STATUS_LIMIT);
  const { id, record } = await findByReference(env, tools, {
    reference: request.headers.get('X-Application-Reference'),
    phone: request.headers.get('X-Application-Phone'),
  });
  if (record.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  if (record.paymentStatus === 'confirmed') {
    throw new HttpError(409, 'Your payment is already confirmed.');
  }
  await countAttempt(env, tools, `adm_up_${id}`, UPLOAD_LIMIT);
  return json(await storeFile(request, env, id, 'payment'), 201);
}
