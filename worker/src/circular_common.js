// Part of circular.js: split out so each file stays short. circular.js re-exports it.
import { query } from './service_account.js';

export const pay = (p = {}) => ({
  schoolPay: p.schoolPay === true, noCash: p.noCash === true,
  bankName: p.bankName ?? '', accountName: p.accountName ?? '', accountNumber: p.accountNumber ?? '',
});

export const dates = (d) => (d ? {
  reportingDate: d.reportingDate, reportingTime: d.reportingTime, note: d.note ?? '',
  // Who signs the letter, when the Registrar's save recorded it.
  ...(typeof d.signedName === 'string' && d.signedName ? {
    signedName: d.signedName.slice(0, 100),
    signedPosition: typeof d.signedPosition === 'string' ? d.signedPosition.slice(0, 100) : '',
  } : {}),
} : null);

// The details the Bursar chose to show about the student: label and value
// text only, so nothing else of the snapshot can leak.
export const bioRows = (list) => (Array.isArray(list) ? list : []).slice(0, 12)
  .map((r) => ({ label: String(r?.label ?? '').slice(0, 40), value: String(r?.value ?? '').slice(0, 200) }))
  .filter((r) => r.label && r.value);

// The parts of a student's circular the Bursar can take out.
export const SECTIONS = ['before', 'fees', 'plan', 'requirements', 'payment', 'reporting'];

export const NO_PLAN = { startMinimum: 0, instalments: [], clearBy: '' };

export const behind = (b) => (b ? {
  tuitionClear: b.tuitionClear === true, tuitionBehind: b.tuitionBehind ?? 0,
  requirementsClear: b.requirementsClear === true,
  requirementsBehind: (b.requirementsBehind ?? []).map((i) => ({ name: i.name, quantity: i.quantity })),
} : null);

// What the student is shown of his own corrections: when and why, never what
// the circular said before.
const corrections = (list = []) => list.map((c) => ({ at: c.at, reason: c.reason }));

export const issuedInfo = (issued) => ({
  kind: issued.kind,
  issuedAt: issued.issuedAt ?? null,
  corrections: corrections(issued.corrections),
  file: issued.kind === 'file' && issued.file ? {
    name: issued.file.name, contentType: issued.file.contentType, size: issued.file.size,
  } : null,
});

// The student's own reminders for this semester, oldest first. Only his own
// payment code is asked for, so no other student's reminder can come back.
export async function remindersFor(env, semester, code) {
  const found = await query(env, '', {
    from: [{ collectionId: 'circular_reminders' }],
    where: { fieldFilter: {
      field: { fieldPath: 'paymentNumber' }, op: 'EQUAL', value: { stringValue: code },
    } },
  });
  return found
    .filter((r) => r.semester === semester)
    .sort((a, b) => a.seq - b.seq)
    .map((r) => ({
      seq: r.seq, sentAt: r.sentAt ?? null, tuitionOwed: r.tuitionOwed ?? 0,
      tuitionBehind: r.tuitionBehind ?? 0, note: r.note ?? '',
      requirementsMissing: r.requirementsMissing ?? [],
      requirementsBehind: r.requirementsBehind ?? [],
    }));
}
