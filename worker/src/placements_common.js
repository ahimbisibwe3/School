// Part of placements.js: split out so each file stays short. placements.js re-exports it.

// 5 reads and writes per student, and 50 Worker subrequests a run on the free
// plan: eight at a time stay inside it. The app sends them in rounds.
export const MAX_BULK = 8;

export const MAX_HOSPITAL = 100;

export const MAX_TEXT = 2000;

export const REQUEST_ID = /^[A-Za-z0-9_-]{16,50}$/;

export const STUDENT_ID = /^[A-Za-z0-9_-]{4,80}$/;

export const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

// The student's placements document: the same key the app uses.
export const placementKey = (number) =>
  number.includes('/') ? number.replaceAll('/', '_') : `N_${number}`;

export function realDay(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

/** The semesters a placement may be in: this one and the next, when set. */

export function semesterWindows(calendar) {
  const windows = [];
  const add = (name, start, end) => {
    if (realDay(start) && realDay(end) && end > start) windows.push({ name, start, end });
  };
  add('this semester', calendar?.startsOn, calendar?.endsOn);
  add('the next semester', calendar?.nextStartsOn, calendar?.nextEndsOn);
  return windows;
}

/** Null when the dates are fine, else what is wrong (as shown to the Registrar). */
