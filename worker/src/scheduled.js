// The daily cron jobs.

import { ACCESS_CLEANUP_CRON, runAccessCleanup } from './recovery.js';
import { ROLLOVER_CRON, runRolloverJob } from './rollover.js';
import { runTrashJob } from './trash.js';
import { REMINDER_CRON, runReminderJob } from './reminders_job.js';
import { sendPush } from './fcm.js';
import { cleanDraftApplications } from './admissions.js';
import { cleanRejectedApplications } from './admissions_decision.js';
import {
  deleteDocument,
  deleteDocuments,
  mergeDocument,
  query,
  read,
  updateDocuments,
} from './service_account.js';
import { deleteUserIfExists } from './auth_admin.js';
import { runDeletionJob } from './account_deletion_job.js';
import { runStudentDeletionJob } from './student_deletion_job.js';

// Daily crons (wrangler.toml), each a separate run with its own subrequest
// budget: the semester clean of Trash at 03:00 UTC, then the semester
// rollover at 03:10 so Trash is clean before the calendar moves on.
export async function scheduled(event, env, ctx) {
  if (event.cron === REMINDER_CRON) {
    ctx.waitUntil(
      runReminderJob(env, { query, sendPush, mergeDocument, deleteDocument })
        .catch((e) => console.error('Reminder job failed', e)),
    );
    return;
  }
  const job =
    event.cron === ROLLOVER_CRON
      ? ['Rollover', () => runRolloverJob(env)]
      : event.cron === ACCESS_CLEANUP_CRON
        ? ['Access cleanup', async () => {
            await runAccessCleanup(env, { query, deleteDocuments });
            await cleanDraftApplications(env, { query, deleteDocument });
            await cleanRejectedApplications(env, { query, deleteDocument });
            await runStudentDeletionJob(env, {
              query, read, deleteDocuments, deleteUser: deleteUserIfExists,
            });
            await runDeletionJob(env, {
              query, read, deleteDocuments, updateDocuments, mergeDocument,
              deleteUser: deleteUserIfExists,
            });
          }]
        : ['Trash', () => runTrashJob(env)];
  ctx.waitUntil(job[1]().catch((e) => console.error(`${job[0]} job failed`, e)));
}
