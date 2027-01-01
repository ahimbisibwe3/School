// Daily: erases the login and personal details of people whose deletion date
// (30 days after they asked, see account_deletion.js) has passed.
//
// Erased: the sign-in (Firebase Auth), profile photo, access code, remembered
// devices, push tokens, and the name, email and phone on the staff record.
// Kept for the school: the staff record itself (role, position, status), the
// files, assignments, marks and reports, which now read "Former staff member".

import { FORMER_NAME } from './account_deletion.js';

// A few a day keeps the run inside the Worker's subrequest limit.
const MAX_PER_RUN = 5;

const equals = (field, value) => ({
  fieldFilter: { field: { fieldPath: field }, op: 'EQUAL', value: { stringValue: value } },
});

// Only a request this Worker made and nobody has undone: still terminated, by
// the same stamp. A reinstated person (status active), or one terminated again
// later (new stamp), is left alone.
function isDue(row) {
  return (
    row.role === 'staffMember' &&
    row.status === 'terminated' &&
    !row.erasedAt &&
    Boolean(row.deletionRequestedAt) &&
    row.terminatedAt === row.deletionRequestedAt
  );
}

async function eraseOne(env, tools, uid, now) {
  const tokens = await tools.query(env, `/notification_devices/${uid}`, {
    from: [{ collectionId: 'tokens' }],
    limit: 500,
  });
  const devices = await tools.query(env, '', {
    from: [{ collectionId: 'staff_devices' }],
    where: equals('uid', uid),
    limit: 500,
  });
  await tools.deleteDocuments(env, [
    ...tokens.map((t) => `notification_devices/${uid}/tokens/${t.id}`),
    ...devices.map((d) => `staff_devices/${d.id}`),
    `access_codes/${uid}`,
    `access_attempts/uid_${uid}`,
    `profiles/${uid}`,
    `staff_applications/${uid}`,
  ]);

  const files = await tools.query(env, '', {
    from: [{ collectionId: 'content_items' }],
    where: equals('formerTutorId', uid),
    limit: 1000,
  });
  for (let i = 0; i < files.length; i += 400) {
    await tools.updateDocuments(
      env,
      files.slice(i, i + 400).map((f) => ({
        path: `content_items/${f.id}`,
        data: { formerTutorName: FORMER_NAME },
      })),
    );
  }

  await tools.deleteUser(env, uid);
  // Last, so a failed run is tried again tomorrow.
  await tools.mergeDocument(env, `staff/${uid}`, {
    name: FORMER_NAME,
    email: '',
    phone: '',
    erasedAt: now,
    // Out of the daily query, so old rows never fill its limit.
    deletionDueAt: null,
  });
}

export async function runDeletionJob(env, tools, now = new Date()) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'staff' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'deletionDueAt' },
        op: 'LESS_THAN_OR_EQUAL',
        value: { timestampValue: now.toISOString() },
      },
    },
    limit: 50,
  });
  // A withdrawn request (reinstated, terminated again) leaves the query too.
  for (const row of rows.filter((r) => !isDue(r))) {
    await tools.mergeDocument(env, `staff/${row.id}`, { deletionDueAt: null });
  }
  let erased = 0;
  for (const row of rows.filter(isDue).slice(0, MAX_PER_RUN)) {
    try {
      await eraseOne(env, tools, row.id, now);
      erased += 1;
    } catch (e) {
      console.error(`Erasing account ${row.id} failed; will retry`, e);
    }
  }
  return { erased };
}
