// Deleting your own staff or tutor account, in two steps.
//
// POST /account/delete-request (signed in, password or Google entered in the
// last five minutes) ends the account now, the way a tutor's resignation does:
// files first (held by the school), then the account is terminated and given
// a date, 30 days on. The daily job in account_deletion_job.js then erases the
// person's login and personal details. The school's records stay.
//
// Only a plain staff member or tutor can ask. The Principal, Deputy,
// Registrar, Bursar and Directors hold the school's data and are handed over
// and terminated by the Directors instead.

import { HttpError } from './common.js';
import { signedInAccount } from './device_common.js';

export const DELETION_DAYS = 30;
export const FORMER_NAME = 'Former staff member';
const REAUTH_SECONDS = 300;
const BATCH = 400;
const DAY_MS = 24 * 60 * 60 * 1000;

const equals = (field, value) => ({
  fieldFilter: { field: { fieldPath: field }, op: 'EQUAL', value: { stringValue: value } },
});

// Marks every file the person uploaded as held by the school. Safe to repeat.
async function holdFiles(env, tools, uid, name, now) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'content_items' }],
    where: equals('uploadedByTutorId', uid),
    limit: 1000,
  });
  const items = rows
    .filter((r) => r.heldBySchool !== true)
    .map((r) => ({
      path: `content_items/${r.id}`,
      data: { heldBySchool: true, formerTutorId: uid, formerTutorName: name, heldAt: now },
    }));
  for (let i = 0; i < items.length; i += BATCH) {
    await tools.updateDocuments(env, items.slice(i, i + BATCH));
  }
}

export async function requestDeletion(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  if (account.role !== 'staffMember') {
    throw new HttpError(
      403,
      'Directors, the Principal, Deputy, Registrar and Bursar cannot delete their own ' +
        'account. Ask the Directors to hand over and end your account.',
    );
  }
  const authTime = Number(account.claims.auth_time) || 0;
  if (Math.floor(Date.now() / 1000) - authTime > REAUTH_SECONDS) {
    throw new HttpError(403, 'Enter your password again to delete your account.');
  }
  const { uid } = account;
  const record = await tools.read(env, `staff/${uid}`);
  const now = new Date();
  const dueAt = new Date(now.getTime() + DELETION_DAYS * DAY_MS);

  await holdFiles(env, tools, uid, record?.name ?? '', now);
  await tools.mergeDocument(env, `staff/${uid}`, {
    status: 'terminated',
    terminationReason: 'resigned',
    terminatedAt: now,
    terminatedBy: uid,
    deletionRequestedAt: now,
    deletionDueAt: dueAt,
    updatedAt: now,
    updatedBy: uid,
  });
  return Response.json({ dueAt: dueAt.toISOString() });
}
