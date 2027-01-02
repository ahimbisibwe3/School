// Daily: erases the app account of each student whose deletion date (30 days
// after they asked, see student_deletion.js) has passed.
//
// Erased: the sign-in (Firebase Auth), the link to the admission number, PIN,
// the student's own photo, username, extra email, push tokens and the account
// kind. The admission number is freed for a new activation.
// Kept for the school: everything on the student's record (results, fees,
// attendance, discipline, contacts, official photo, questions asked).
//
// The sign-in goes first and the request record last: the record is what
// finds the account again, so a run that fails part way is tried again
// tomorrow.

import { aliasId } from './student_email_common.js';

// A few a day keeps the run inside the Worker's subrequest limit.
const MAX_PER_RUN = 5;

const isDue = (row, now) => Boolean(row.dueAt) && Date.parse(row.dueAt) <= now.getTime();

async function eraseOne(env, tools, uid) {
  const link = await tools.read(env, `student_links/${uid}`);
  await tools.deleteUser(env, uid);
  if (!link) {
    // Already unlinked (for example by the Registrar): nothing left but the request.
    await tools.deleteDocuments(env, [`student_deletions/${uid}`]);
    return;
  }

  const keys = new Set([link.admissionKey].filter(Boolean));
  const owned = [];
  for (const key of keys) {
    // Only free a number this account owns.
    if ((await tools.read(env, `student_link_owners/${key}`))?.uid === uid) {
      owned.push(`student_link_owners/${key}`);
    }
  }
  const tokens = await tools.query(env, `/notification_devices/${uid}`, {
    from: [{ collectionId: 'tokens' }],
    limit: 500,
  });
  const reminders = await tools.query(env, '', {
    from: [{ collectionId: 'reminders' }],
    where: { fieldFilter: { field: { fieldPath: 'uid' }, op: 'EQUAL', value: { stringValue: uid } } },
    limit: 400,
  });
  const paths = [
    ...reminders.map((r) => `reminders/${r.id}`),
    ...tokens.map((t) => `notification_devices/${uid}/tokens/${t.id}`),
    ...[...keys].map((key) => `student_profiles/${key}`),
    ...(link.username ? [`student_usernames/${link.username}`] : []),
    ...(link.aliasEmail ? [`student_email_aliases/${await aliasId(env, link.aliasEmail)}`] : []),
    ...owned,
    `student_pins/${uid}`,
    `account_kinds/${uid}`,
    `user_blocks/${uid}`,
    `student_links/${uid}`,
    `student_deletions/${uid}`,
  ];
  await tools.deleteDocuments(env, paths);
}

export async function runStudentDeletionJob(env, tools, now = new Date()) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'student_deletions' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'dueAt' },
        op: 'LESS_THAN_OR_EQUAL',
        value: { timestampValue: now.toISOString() },
      },
    },
    limit: 50,
  });
  let erased = 0;
  for (const row of rows.filter((r) => isDue(r, now)).slice(0, MAX_PER_RUN)) {
    try {
      await eraseOne(env, tools, row.id);
      erased += 1;
    } catch (e) {
      console.error(`Erasing student account ${row.id} failed; will retry`, e);
    }
  }
  return { erased };
}
