// A student's or parent's circular. POST /circular with the same check as
// /fees ({code} and a student's Bearer token, or {code, guardian, answers}).
// Returns the student's own issued circular for the newest published semester:
// his class, his dates and his own balance from before, frozen when it was
// given to him. Never another class or another student, and nothing until the
// Bursar has given it.

import { HttpError } from './common.js';
import { read, query } from './service_account.js';
import { identify } from './fees_identity.js';
import { pickIssued } from './circular_pick.js';

const pay = (p = {}) => ({
  schoolPay: p.schoolPay === true, noCash: p.noCash === true,
  bankName: p.bankName ?? '', accountName: p.accountName ?? '', accountNumber: p.accountNumber ?? '',
});

const dates = (d) => (d ? {
  reportingDate: d.reportingDate, reportingTime: d.reportingTime, note: d.note ?? '',
} : null);

// The details the Bursar chose to show about the student: label and value
// text only, so nothing else of the snapshot can leak.
const bioRows = (list) => (Array.isArray(list) ? list : []).slice(0, 12)
  .map((r) => ({ label: String(r?.label ?? '').slice(0, 40), value: String(r?.value ?? '').slice(0, 200) }))
  .filter((r) => r.label && r.value);

// The parts of a student's circular the Bursar can take out.
const SECTIONS = ['before', 'fees', 'plan', 'requirements', 'payment', 'reporting'];
const NO_PLAN = { startMinimum: 0, instalments: [], clearBy: '' };

const behind = (b) => (b ? {
  tuitionClear: b.tuitionClear === true, tuitionBehind: b.tuitionBehind ?? 0,
  requirementsClear: b.requirementsClear === true,
  requirementsBehind: (b.requirementsBehind ?? []).map((i) => ({ name: i.name, quantity: i.quantity })),
} : null);

// What the student is shown of his own corrections: when and why, never what
// the circular said before.
const corrections = (list = []) => list.map((c) => ({ at: c.at, reason: c.reason }));

const issuedInfo = (issued) => ({
  kind: issued.kind,
  issuedAt: issued.issuedAt ?? null,
  corrections: corrections(issued.corrections),
  file: issued.kind === 'file' && issued.file ? {
    name: issued.file.name, contentType: issued.file.contentType, size: issued.file.size,
  } : null,
});

// The student's own reminders for this semester, oldest first. Only his own
// payment code is asked for, so no other student's reminder can come back.
async function remindersFor(env, semester, code) {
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

// A circular is per student: it exists for him only once the Bursar has given
// it to him, and then he is shown that frozen copy, not the live class block.
export async function circular(request, env) {
  const { code, records } = await identify(request, env, 'You do not have access to this circular.');
  const latest = [...records].sort((a, b) => b.year - a.year || b.semester - a.semester)[0];
  const picked = await pickIssued(env, code);
  if (!picked) throw new HttpError(404, 'Your circular has not been given to you yet.');
  const { head, issued } = picked;
  const student = {
    name: latest.name, programType: latest.programType, year: latest.year, semester: latest.semester,
  };
  const base = {
    student, issued: issuedInfo(issued),
    reminders: await remindersFor(env, head.id, code),
  };
  const headers = { 'Cache-Control': 'no-store' };
  if (issued.kind === 'file') {
    return Response.json({
      ...base, circular: { semester: head.id, title: head.title }, class: null,
      dates: null, balance: null,
    }, { headers });
  }
  const snap = issued.snapshot ?? {};
  const block = snap.class ?? {};
  const hidden = new Set(Array.isArray(snap.hidden) ? snap.hidden : []);
  return Response.json({
    ...base,
    circular: {
      semester: head.id, title: snap.title, intro: snap.intro, closing: snap.closing,
      payment: pay(hidden.has('payment') ? {} : snap.payment), publishedAt: head.publishedAt ?? null,
      bio: bioRows(snap.bio),
    },
    class: {
      classKey: issued.classKey, label: block.label,
      lines: hidden.has('fees') ? [] : block.lines, total: hidden.has('fees') ? 0 : block.total,
      plan: hidden.has('plan') ? NO_PLAN : block.plan, requirements: hidden.has('requirements') ? [] : block.requirements,
    },
    dates: hidden.has('reporting') ? null : dates(snap.dates),
    balance: hidden.has('before') ? null : behind(snap.balance),
    removed: SECTIONS.filter((s) => hidden.has(s)),
  }, { headers });
}
