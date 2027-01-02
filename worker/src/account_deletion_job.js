// Daily: ends and erases the accounts whose deletion date (30 days after the
// person asked, see account_deletion.js) has passed.
//
// Erased: the sign-in (Firebase Auth), profile photo, access code, remembered
// devices, push tokens, and the name, email and phone on the staff record.
// Kept for the school: the staff record itself (role, position, status), the
// files, assignments, marks and reports, which now read "Former staff member".

import { FORMER_NAME, holdFiles } from './account_deletion.js';

// A few a day keeps the run inside the Worker's subrequest limit.
const MAX_PER_RUN = 5;

const equals = (field, value) => ({
  fieldFilter: { field: { fieldPath: field }, op: 'EQUAL', value: { stringValue: value } },
});

// Ends the account first, so a person still signed in loses access even if the
// erasing below has to be tried again. An account the school already ended
// keeps the school's reason.
async function endAccount(env, tools, uid, record, now) {
  await holdFiles(env, tools, uid, record.name ?? '', now);
  if (record.status === 'terminated') return;
  await tools.mergeDocument(env, `staff/${uid}`, {
    status: 'terminated',
    terminationReason: 'resigned',
    terminatedAt: now,
    terminatedBy: uid,
    updatedAt: now,
    updatedBy: uid,
  });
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
  const reminders = await tools.query(env, '', {
    from: [{ collectionId: 'reminders' }],
    where: equals('uid', uid),
    limit: 400,
  });
  await tools.deleteDocuments(env, [
    ...reminders.map((r) => `reminders/${r.id}`),
    ...tokens.map((t) => `notification_devices/${uid}/tokens/${t.id}`),
    ...devices.map((d) => `staff_devices/${d.id}`),
    `access_codes/${uid}`,
    `access_attempts/uid_${uid}`,
    `profiles/${uid}`,
    `user_blocks/${uid}`,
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
  await tools.mergeDocument(env, `staff/${uid}`, {
    name: FORMER_NAME,
    email: '',
    phone: '',
    erasedAt: now,
  });
  // Last, so a failed run is tried again tomorrow.
  await tools.deleteDocuments(env, [`staff_deletions/${uid}`]);
}

export async function runDeletionJob(env, tools, now = new Date()) {
  const due = await tools.query(env, '', {
    from: [{ collectionId: 'staff_deletions' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'dueAt' },
        op: 'LESS_THAN_OR_EQUAL',
        value: { timestampValue: now.toISOString() },
      },
    },
    limit: MAX_PER_RUN,
  });
  let erased = 0;
  for (const { id } of due) {
    try {
      const record = await tools.read(env, `staff/${id}`);
      // Gone, already erased, or moved to a senior role since asking.
      if (!record || record.erasedAt || record.role !== 'staffMember') {
        await tools.deleteDocuments(env, [`staff_deletions/${id}`]);
        continue;
      }
      await endAccount(env, tools, id, record, now);
      await eraseOne(env, tools, id, now);
      erased += 1;
    } catch (e) {
      console.error(`Erasing account ${id} failed; will retry`, e);
    }
  }
  return { erased };
}
