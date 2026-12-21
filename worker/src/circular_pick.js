// Which published circular, and which class block, a student is shown.

import { query, read } from './service_account.js';
import { nextSemester } from './tracks.js';

export const classKey = (type, year, semester) => `${type}_Y${year}S${semester}`;

// Which of a student's circulars he is shown. A circular reaches him only once
// the Bursar has given it to him, so his own issued circulars are the
// candidates. The most specific published one wins: his own, then his class's,
// then his set's; among equals, the most recently published.
const RANK = { student: 3, class: 2, set: 1 };

export async function pickIssued(env, code) {
  const issuedList = await query(env, '', {
    from: [{ collectionId: 'circular_issued' }],
    where: { fieldFilter: {
      field: { fieldPath: 'paymentNumber' }, op: 'EQUAL', value: { stringValue: code },
    } },
  });
  let best = null;
  for (const issued of issuedList) {
    if (!issued.semester) continue;
    const head = await read(env, `circulars/${issued.semester}`);
    if (!head || head.status !== 'published') continue;
    const rank = RANK[head.scope] ?? 0;
    const when = String(head.publishedAt ?? '');
    if (
      !best || rank > best.rank ||
      (rank === best.rank && (when > best.when || (when === best.when && issued.semester > best.head.id)))
    ) best = { rank, when, head: { ...head, id: issued.semester }, issued };
  }
  return best;
}

// A circular announces the next semester, so the class a student moves up to
// comes first. A student whose class has no later semester, or whose circular
// still names the class they are in, falls back to the class they are in.
export function candidateKeys(record) {
  const next = nextSemester(record.programType, record.year, record.semester);
  return [
    ...(next.held ? [] : [classKey(record.programType, next.year, next.semester)]),
    classKey(record.programType, record.year, record.semester),
  ];
}

// Reads only the student's own class block, never the others.
export async function blockFor(env, circularId, keys) {
  for (const key of keys) {
    const block = await read(env, `circulars/${circularId}/classes/${key}`);
    if (block) return { key, block };
  }
  return null;
}
