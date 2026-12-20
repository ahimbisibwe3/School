// Which published circular, and which class block, a student is shown.

import { query, read } from './service_account.js';
import { nextSemester } from './tracks.js';

export const classKey = (type, year, semester) => `${type}_Y${year}S${semester}`;

// The newest published circular. Ids are YYYY-MM, so the biggest id is newest.
export async function newestPublished(env) {
  const found = await query(env, '', {
    from: [{ collectionId: 'circulars' }],
    where: { fieldFilter: {
      field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'published' },
    } },
  });
  return found.sort((a, b) => (a.id < b.id ? 1 : -1))[0] ?? null;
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
