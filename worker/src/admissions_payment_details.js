import { HttpError } from './common.js';
import { body, holds, json, staffCaller } from './admissions_common.js';
import { phone } from './admissions_form.js';
import { APPLICATION_FEE, NETWORKS, requireBursar } from './admissions_payment.js';

export async function payments(request, env, tools) {
  await staffCaller(request, env, tools,
    (s) => s.role === 'bursar' || holds(s, 'bursarAssistant'),
    'Only the Bursar’s office can see payments.');
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'submitted' },
      },
    },
    limit: 500,
  });
  // Only what is needed to match money to a person.
  return json({
    payments: rows.map((r) => ({
      id: r.id,
      reference: r.reference,
      fullName: r.fullName,
      phone: r.phone,
      intake: r.intake,
      paymentStatus: r.paymentStatus,
      payment: r.payment,
      submittedAt: r.submittedAt,
    })),
  });
}

export async function paymentDetails(env, tools) {
  const saved = await tools.read(env, 'admission_settings/payment');
  return json({ amount: APPLICATION_FEE, currency: 'UGX', methods: saved?.methods ?? [] });
}

export async function savePaymentDetails(request, env, tools) {
  const bursar = await requireBursar(request, env, tools);
  const { methods } = await body(request);
  if (!Array.isArray(methods) || methods.length > 4) {
    throw new HttpError(400, 'Enter the numbers to pay to.');
  }
  const clean = methods.map((m) => {
    const name = typeof m?.name === 'string' ? m.name.trim() : '';
    // A merchant code is digits only; a phone number is stored with +256.
    const given = typeof m?.number === 'string' ? m.number.replace(/\s/g, '') : '';
    if (!NETWORKS.includes(m?.method) || name.length < 2 || name.length > 80) {
      throw new HttpError(400, 'Give the network and account name for each number.');
    }
    const number = /^[0-9]{4,8}$/.test(given) ? given : phone(given);
    return { method: m.method, number, name };
  });
  await tools.writeDocument(env, 'admission_settings/payment', {
    methods: clean, updatedBy: bursar.uid, updatedAt: new Date(),
  });
  return json({ methods: clean });
}
