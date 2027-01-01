import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_BULK, assignPlacement, overlapProblem, placementKey, placementProblem,
  realDay, semesterWindows,
} from '../src/placements.js';
import { env, calendar, post, PLACEMENT, N1, N2, item, toolsFor } from './_placements_shared.js';

describe('placement dates', () => {
  it('builds the two semester windows, only from complete dates', () => {
    assert.equal(semesterWindows(calendar).length, 2);
    assert.equal(semesterWindows({ startsOn: '2026-08-03', endsOn: '2026-12-18' }).length, 1);
    assert.equal(semesterWindows({}).length, 0);
    assert.equal(semesterWindows({ startsOn: '2026-12-18', endsOn: '2026-08-03' }).length, 0);
  });

  it('accepts a placement inside this semester or inside the next, edges included', () => {
    assert.equal(placementProblem('2026-08-03', '2026-12-18', calendar), null);
    assert.equal(placementProblem('2027-01-11', '2027-03-01', calendar), null);
  });

  it('refuses the end before the start, and dates that are not real', () => {
    assert.match(placementProblem('2026-10-15', '2026-09-01', calendar), /before the start/);
    assert.match(placementProblem('2026-02-30', '2026-09-01', calendar), /real/);
    assert.equal(realDay('2026-02-30'), false);
  });

  it('refuses a placement before, after or between the semesters', () => {
    assert.match(placementProblem('2026-07-01', '2026-09-01', calendar), /starts before the semester/);
    assert.match(placementProblem('2026-12-01', '2026-12-30', calendar), /ends after this semester \(ends 2026-12-18\)/);
    assert.match(placementProblem('2026-12-20', '2027-01-05', calendar), /between two semesters/);
    assert.match(placementProblem('2027-12-01', '2027-12-10', calendar), /starts after/);
    assert.match(placementProblem('2027-05-01', '2027-06-30', calendar), /ends after the next semester/);
  });

  it('needs the semester dates to be set', () => {
    assert.match(placementProblem('2026-09-01', '2026-10-01', {}), /Set the semester dates/);
  });

  it('finds an overlap with another placement, not with itself', () => {
    const others = [{ id: 'a', hospital: 'Mbarara', startDate: '2026-09-10', endDate: '2026-09-30' }];
    assert.match(overlapProblem(others, 'b', '2026-09-01', '2026-09-10'), /Mbarara/);
    assert.equal(overlapProblem(others, 'b', '2026-10-01', '2026-10-15'), null);
    assert.equal(overlapProblem(others, 'a', '2026-09-10', '2026-09-30'), null);
    assert.equal(overlapProblem([], 'b', '2026-09-01', '2026-09-10'), null);
  });

  it('keys the document like the app does', () => {
    assert.equal(placementKey('ADM-JULY26-CN-001'), 'N_ADM-JULY26-CN-001');
    assert.equal(placementKey('KSM/2021/001'), 'KSM_2021_001');
  });
});
