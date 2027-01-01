// A student's or parent's circular. POST /circular with the same check as
// /fees ({code} and a student's Bearer token, or {code, guardian, answers}).
// Returns the student's own issued circular for the newest published semester:
// his class, his dates and his own balance from before, frozen when it was
// given to him. Never another class or another student, and nothing until the
// Bursar has given it.

import { HttpError } from './common.js';
import { identify } from './fees_identity.js';
import { pickIssued } from './circular_pick.js';
import { NO_PLAN, SECTIONS, behind, bioRows, dates, issuedInfo, pay, remindersFor } from './circular_common.js';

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
