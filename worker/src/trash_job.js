import { DEFAULT_TOOLS, REMINDER_DAYS, addDays, emptyTrash, isRealDate, notify, schoolDay } from './trash.js';

/**
 * Does today's work and says what it did: 'cleaned', 'partial' (more to
 * delete next run), 'reminded' or 'none'.
 */
export async function runTrashJob(env, tools = DEFAULT_TOOLS, now = new Date()) {
  const semester = await tools.read(env, 'settings/semester');
  const endsOn = semester?.endsOn;
  if (typeof endsOn !== 'string' || !isRealDate(endsOn)) return { action: 'none' };

  const today = schoolDay(now);

  if (today > endsOn) {
    if (semester.cleanedFor === endsOn) return { action: 'none' };
    const { removed, done } = await emptyTrash(env, tools);
    if (!done) return { action: 'partial', removed };
    await notify(
      env, tools, 'trash_cleaned', endsOn, 'Trash was emptied',
      `The semester ended on ${endsOn}, so ${removed} item${removed === 1 ? '' : 's'} ` +
        'in Trash were deleted for good.',
    );
    await tools.mergeDocument(env, 'settings/semester', { cleanedFor: endsOn });
    return { action: 'cleaned', removed };
  }

  if (today >= addDays(endsOn, -REMINDER_DAYS) && semester.reminderFor !== endsOn) {
    await notify(
      env, tools, 'trash_reminder', endsOn, 'Trash will be emptied soon',
      `The semester ends on ${endsOn}. Everything in Trash is deleted for good the ` +
        'day after. Restore anything you still need before then.',
    );
    await tools.mergeDocument(env, 'settings/semester', { reminderFor: endsOn });
    return { action: 'reminded' };
  }

  return { action: 'none' };
}
