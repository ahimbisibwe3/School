// Fees via service account, only after the check. POST /fees {code} with a
// student's Bearer token, or {code, guardian, answers} for parents (two of
// ANSWER_FIELDS). The check itself is in fees_identity.js.

import { query, read } from './service_account.js';
import { identify } from './fees_identity.js';

export async function fees(request, env) {
  const { code, records } = await identify(request, env);

  records.sort((a, b) => b.year - a.year || b.semester - a.semester);
  const out = [];
  const people = new Map();
  const person = async (uid) => {
    if (typeof uid !== 'string' || !uid) return null;
    if (!people.has(uid)) {
      const s = await read(env, `staff/${uid}`);
      people.set(uid, s && s.name ? { name: s.name, position: s.position || s.role || '' } : null);
    }
    return people.get(uid);
  };
  for (const r of records) {
    const payments = await query(env, `/student_fees/${r.id}`, {
      from: [{ collectionId: 'payments' }],
      orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'DESCENDING' }],
    });
    out.push({
      paymentNumber: code, admissionNumber: r.admissionNumber, name: r.name, programType: r.programType,
      year: r.year, semester: r.semester, tuition: r.tuition, broughtForward: r.broughtForward ?? 0, paid: r.paid,
      payments: await Promise.all(payments.map(async (p) => ({
        amount: p.amount, method: p.method, reference: p.reference, createdAt: p.createdAt,
        paidAt: p.paidAt ?? null,
        recordedBy: await person(p.recordedBy),
        preparedBy: await person(p.preparedBy),
      }))),
    });
  }
  return Response.json({ records: out }, { headers: { 'Cache-Control': 'no-store' } });
}

export { read, query };
export { DAILY_LOOKUPS, ANSWER_FIELDS, kampalaDay } from './fees_common.js';
