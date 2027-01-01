// Daily server job (cron, see wrangler.toml). On the Registrar's "next semester
// starts on" date it moves every Active student up one semester, without
// waiting for exams. Everyone else is held where they are: pushed back, on
// leave, completed, transferred out, terminated, and students already in their
// track's last semester.
//
// Safe to run again at any time. Each student is stamped `rolledFor: <start
// date>` in the same write that moves them, so a run that stops half way
// carries on where it left off and never moves anyone twice. A run does at most
// MAX_PAGES pages (free plan: 50 subrequests a run); the next run continues.
//
// Touches only `students` (year, semester, rolledFor), its own notices and the
// markers on `settings/semester`.

import { createDocument, mergeDocument, query, read, updateDocuments } from './service_account.js';

// The cron (wrangler.toml, second entry) that runs this job; index.js uses it
// to tell the two daily runs apart.
export const ROLLOVER_CRON = '10 3 * * *';

export const DEFAULT_TOOLS = { read, query, createDocument, mergeDocument, updateDocuments };

// One commit takes at most 500 writes. Each page is one read and at most one
// commit, so 15 pages stay well inside the 50 subrequests of a run.
export const PAGE = 500;

export const MAX_PAGES = 15;

// Held reasons worth telling the Registrar about. Archived and graduated
// students are old records, not held ones.
export const HELD_LABELS = {
  pushedBack: 'pushed back',
  onLeave: 'on leave',
  completedCourse: 'completed their course',
  transferredOut: 'transferred out',
  courseTerminated: 'terminated',
  terminated: 'terminated',
  retake: 'on retake',
  suspended: 'suspended',
  last: 'in their last semester',
};

const FIELDS = ['programType', 'year', 'semester', 'status', 'rolledFor'];

async function activeRegistrars(env, tools) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'staff' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'role' },
        op: 'EQUAL',
        value: { stringValue: 'registrar' },
      },
    },
  });
  return rows.filter((r) => r.status === 'active').map((r) => r.id);
}

// One notice per Registrar and key; a repeat is a no-op (id already used).
export async function notify(env, tools, kind, key, title, body) {
  for (const uid of await activeRegistrars(env, tools)) {
    await tools.createDocument(env, 'notices', `${kind}_${key}_${uid}`, {
      toUid: uid,
      kind,
      title,
      body,
      fromUid: 'system',
      fromName: 'CONFIGSCH',
      createdAt: new Date(),
      readAt: null,
    });
  }
}

// Students after `afterId` (all of them when null), in id order.
export function studentPage(env, afterId) {
  const q = {
    from: [{ collectionId: 'students' }],
    select: { fields: FIELDS.map((fieldPath) => ({ fieldPath })) },
    orderBy: [{ field: { fieldPath: '__name__' }, direction: 'ASCENDING' }],
    limit: PAGE,
  };
  if (afterId) {
    q.startAt = {
      values: [{
        referenceValue:
          `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/students/${afterId}`,
      }],
      before: false,
    };
  }
  return q;
}

export { runRolloverJob } from './rollover_job.js';
