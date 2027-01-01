import { isRealDate, schoolDay } from './trash.js';
import { DEFAULT_TOOLS, notify } from './rollover.js';
import { moveStudents, remindMissingDates, summary } from './rollover_students.js';

/**
 * Does today's work and says what it did: 'rolled' (students moved and the
 * calendar advanced), 'moved' (students moved, calendar waits for the Trash
 * clean), 'partial' (more students next run), 'promoted' (calendar advanced),
 * 'reminded' or 'none'.
 */
export async function runRolloverJob(env, tools = DEFAULT_TOOLS, now = new Date()) {
  const sem = await tools.read(env, 'settings/semester');
  if (!sem) return { action: 'none' };

  const today = schoolDay(now);
  const start = sem.nextStartsOn;
  const hasStart = isRealDate(start);
  const hasEnd = isRealDate(sem.nextEndsOn);

  if (!hasStart || today < start) {
    // Nothing to do yet; remind daily once the semester has ended and the next
    // dates are still missing.
    if (isRealDate(sem.endsOn) && today >= sem.endsOn && !(hasStart && hasEnd)) {
      await remindMissingDates(env, tools, today, sem.endsOn);
      return { action: 'reminded' };
    }
    return { action: 'none' };
  }

  let moved = null;
  if (sem.studentsRolledFor !== start) {
    const tally = await moveStudents(env, tools, start);
    if (!tally.done) return { action: 'partial', moved: tally.moved };
    await notify(
      env, tools, 'semester_rollover', start, 'Students moved up',
      summary(tally, start, hasEnd),
    );
    await tools.mergeDocument(env, 'settings/semester', { studentsRolledFor: start });
    moved = tally.moved;
  }

  // The Trash clean for the old end date runs on that date's `endsOn`; do not
  // replace it until that clean is done.
  const end = sem.endsOn;
  if (isRealDate(end) && today > end && sem.cleanedFor !== end) {
    return { action: 'moved', moved };
  }

  await tools.mergeDocument(env, 'settings/semester', {
    startsOn: start,
    endsOn: hasEnd ? sem.nextEndsOn : null,
    nextStartsOn: null,
    nextEndsOn: null,
  });
  return moved === null ? { action: 'promoted' } : { action: 'rolled', moved };
}
