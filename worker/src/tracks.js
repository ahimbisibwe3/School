// Semesters in each year of each track. Mirrors kTrackDefinitions in
// lib/core/constants/academic_structure.dart; keep the two in step (a test pins
// the totals).
export const SEMESTERS_PER_YEAR = {
  certificateMidwifery: [2, 2, 1],
  certificateNursing: [2, 2, 1],
  diplomaDirectMidwifery: [2, 2, 2],
  diplomaDirectNursing: [2, 2, 2],
  diplomaExtensionMidwifery: [2, 1],
  diplomaExtensionNursing: [2, 1],
};

/**
 * Where a student moves up to: `{ year, semester }`. A student in the track's
 * last semester, or one whose track or place is not valid, does not move:
 * `{ held: 'last' }` or `{ held: 'unknown' }`.
 */
export function nextSemester(programType, year, semester) {
  const counts = Object.hasOwn(SEMESTERS_PER_YEAR, programType)
    ? SEMESTERS_PER_YEAR[programType]
    : null;
  if (!counts) return { held: 'unknown' };
  if (!Number.isInteger(year) || year < 1 || year > counts.length) {
    return { held: 'unknown' };
  }
  if (!Number.isInteger(semester) || semester < 1 || semester > counts[year - 1]) {
    return { held: 'unknown' };
  }
  if (semester < counts[year - 1]) return { year, semester: semester + 1 };
  if (year < counts.length) return { year: year + 1, semester: 1 };
  return { held: 'last' };
}
