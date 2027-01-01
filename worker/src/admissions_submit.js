import { HttpError } from './common.js';
import { body, json } from './admissions_common.js';
import { paymentFrom, reservePayment, tellBursars } from './admissions_payment.js';
import { activeWith, tell } from './approval_events.js';
import { phone } from './admissions_form.js';
import { filesProblem, listFiles } from './admissions_files.js';
import { newReference, openIntakes, ownApplication } from './admissions_start.js';

export async function submit(request, env, tools, id) {
  const record = await ownApplication(request, env, tools, id);
  // A repeat (say after a lost reply) gets the same reference back.
  if (record.status !== 'draft') return json({ reference: record.reference });
  const payment = paymentFrom((await body(request)).payment, { atSchool: true });
  // Mobile money must come with a screenshot of the payment message.
  const problem = filesProblem(await listFiles(env, id), {
    needsProof: payment.method !== 'school',
  });
  if (problem) throw new HttpError(409, problem);
  if (!(await openIntakes(env, tools)).some((i) => i.id === record.intake)) {
    throw new HttpError(409, 'That intake is no longer taking applications.');
  }

  // Before anything is final, so a used transaction ID stops the submit.
  await reservePayment(env, tools, id, payment);

  let lock = await tools.read(env, `admission_submissions/${id}`);
  if (!lock) {
    const reference = await newReference(env, tools, id);
    lock = await tools.createDocument(env, 'admission_submissions', id, { reference })
      ? { reference }
      : await tools.read(env, `admission_submissions/${id}`);
  }
  const { draftSince, ...kept } = record;
  await tools.writeDocument(env, `admission_applications/${id}`, {
    ...kept,
    createdAt: new Date(record.createdAt),
    status: 'submitted',
    paymentStatus: payment.method === 'school' ? 'unpaid' : 'awaiting',
    payment,
    reference: lock.reference,
    submittedAt: new Date(),
  });

  // The application is saved; a failed notice must not fail the applicant.
  try {
    const registrars = await activeWith(env, tools, ['registrar']);
    await tell(env, tools, registrars, (person) => ({
      id: `adm_${id}_${person.id}`,
      kind: 'admission_application',
      title: 'New admission application',
      body: `${record.fullName} applied for the ${record.intake} intake ` +
        `(${lock.reference}).`,
      fromUid: 'system',
      fromName: record.fullName,
      ref: { type: 'admission_application', id },
    }));
  } catch (error) {
    console.error('Admission notice failed', error.message);
  }
  if (payment.method !== 'school') {
    await tellBursars(env, tools, id, { ...record, reference: lock.reference, payment });
  }
  return json({ reference: lock.reference });
}

// The same answer for a wrong reference and a wrong phone number.
export async function findByReference(env, tools, given) {
  const reference = typeof given.reference === 'string'
    ? given.reference.trim().toUpperCase() : '';
  const number = phone(given.phone);
  const missing = new HttpError(404, 'Check the phone number or reference number.');
  if (!/^CONFIGSCH-\d{4}-\d{6}$/.test(reference)) throw missing;
  const pointer = await tools.read(env, `admission_references/${reference}`);
  const record = pointer &&
    await tools.read(env, `admission_applications/${pointer.applicationId}`);
  if (!record || record.reference !== reference || record.phone !== number) throw missing;
  return { id: pointer.applicationId, record };
}
