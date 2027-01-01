// Part of placements.js: split out so each file stays short. placements.js re-exports it.
import { HttpError } from './common.js';
import { MAX_HOSPITAL, MAX_TEXT, realDay, semesterWindows } from './placements_common.js';

export function placementProblem(start, end, calendar) {
  if (!realDay(start) || !realDay(end)) return 'Choose a real start and end date.';
  if (end < start) return 'The end date is before the start date.';
  const windows = semesterWindows(calendar);
  if (windows.length === 0) {
    return 'Set the semester dates first (Registrar, Semester calendar).';
  }
  if (windows.some((w) => start >= w.start && end <= w.end)) return null;
  const first = windows[0];
  const starting = windows.find((w) => start >= w.start && start <= w.end);
  if (starting) return `The placement ends after ${starting.name} (ends ${starting.end}).`;
  if (start < first.start) return `The placement starts before the semester (starts ${first.start}).`;
  const last = windows[windows.length - 1];
  if (start > last.end) return `The placement starts after ${last.name} ends (${last.end}).`;
  return 'The placement falls between two semesters. Placements cannot run through the break.';
}

/** Null when free, else the placement it collides with. [items] is a list. */

export function overlapProblem(items, id, start, end) {
  for (const other of items ?? []) {
    if (other.id === id || typeof other.startDate !== 'string') continue;
    if (start <= other.endDate && other.startDate <= end) {
      return `It overlaps the placement at ${other.hospital} (${other.startDate} to ${other.endDate}).`;
    }
  }
  return null;
}

export function cleanPlacement(raw) {
  const text = (v) => (typeof v === 'string' ? v.trim() : '');
  const placement = {
    hospital: text(raw?.hospital),
    activities: text(raw?.activities),
    experience: text(raw?.experience),
    startDate: raw?.startDate,
    endDate: raw?.endDate,
  };
  if (placement.hospital.length < 1 || placement.hospital.length > MAX_HOSPITAL ||
      placement.activities.length < 1 || placement.activities.length > MAX_TEXT ||
      placement.experience.length < 1 || placement.experience.length > MAX_TEXT) {
    throw new HttpError(400, 'Enter the hospital, the activities and the experience to gain.');
  }
  return placement;
}
