import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { addDays, schoolDay } from '../src/trash.js';
import {
  at,
} from './_trash_helpers.js';

describe('Trash job dates', () => {
  it('uses East Africa Time for the school day', () => {
    assert.equal(schoolDay(at('2026-12-19T20:59:00Z')), '2026-12-19');
    assert.equal(schoolDay(at('2026-12-19T21:00:00Z')), '2026-12-20');
  });

  it('adds days across month ends', () => {
    assert.equal(addDays('2026-12-20', -3), '2026-12-17');
    assert.equal(addDays('2027-01-02', -3), '2026-12-30');
  });
});
