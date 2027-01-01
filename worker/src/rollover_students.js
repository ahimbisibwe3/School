import { nextSemester } from './tracks.js';
import { HELD_LABELS, MAX_PAGES, PAGE, notify, studentPage } from './rollover.js';

/**
 * Moves students up for `start`. Returns the counts and whether every student
 * was seen. `moved` includes students moved by an earlier, interrupted run.
 */
export async function moveStudents(env, tools, start) {
  const tally = { moved: 0, held: {} };
  const hold = (reason) => {
    if (Object.hasOwn(HELD_LABELS, reason)) {
      tally.held[reason] = (tally.held[reason] ?? 0) + 1;
    }
  };
  let afterId = null;
  for (let page = 0; page < MAX_PAGES; page++) {
    const rows = await tools.query(env, '', studentPage(env, afterId));
    const updates = [];
    for (const s of rows) {
      const status = s.status ?? 'active'; // a missing status means active
      if (status !== 'active') {
        hold(status);
        continue;
      }
      if (s.rolledFor === start) {
        tally.moved++; // done by an earlier run
        continue;
      }
      const next = nextSemester(s.programType, s.year, s.semester);
      if (next.held) {
        hold(next.held);
        continue;
      }
      updates.push({
        path: `students/${s.id}`,
        data: { year: next.year, semester: next.semester, rolledFor: start },
      });
    }
    await tools.updateDocuments(env, updates);
    tally.moved += updates.length;
    if (rows.length < PAGE) return { ...tally, done: true };
    afterId = rows[rows.length - 1].id;
  }
  return { ...tally, done: false };
}

const plural = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`;

export function summary(tally, start, hasEnd) {
  const held = Object.entries(tally.held)
    .map(([reason, n]) => `${n} ${HELD_LABELS[reason]}`)
    .join(', ');
  return (
    `The semester starting ${start} has begun. ${plural(tally.moved, 'student')} ` +
    'moved up one semester.' +
    (held ? ` Held where they are: ${held}.` : '') +
    (hasEnd ? '' : " The semester's end date is not set; set it on the Semester calendar.")
  );
}

export async function remindMissingDates(env, tools, today, endsOn) {
  await notify(
    env, tools, 'calendar_missing', today, "Set the next semester's dates",
    `The semester ended on ${endsOn}. Enter when the next one starts and ends on ` +
      'the Semester calendar, so students move up on time.',
  );
}
