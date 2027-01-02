import { ACCESS_CLEANUP_CRON } from '../src/recovery.js';
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { ROLLOVER_CRON } from '../src/rollover.js';
import { nextSemester, SEMESTERS_PER_YEAR } from '../src/tracks.js';
import {
  at,
  student,
} from './_rollover_helpers.js';

import { REMINDER_CRON } from '../src/reminders_job.js';
describe('track table', () => {
  it('matches the six tracks of the app', () => {
    const total = (k) => SEMESTERS_PER_YEAR[k].reduce((a, b) => a + b, 0);
    assert.equal(total('certificateNursing'), 5);
    assert.equal(total('certificateMidwifery'), 5);
    assert.equal(total('diplomaDirectNursing'), 6);
    assert.equal(total('diplomaDirectMidwifery'), 6);
    assert.equal(total('diplomaExtensionNursing'), 3);
    assert.equal(total('diplomaExtensionMidwifery'), 3);
  });

  it('moves up within a year, across years, and stops at the last semester', () => {
    assert.deepEqual(nextSemester('certificateNursing', 1, 1), { year: 1, semester: 2 });
    assert.deepEqual(nextSemester('certificateNursing', 1, 2), { year: 2, semester: 1 });
    assert.deepEqual(nextSemester('certificateNursing', 2, 2), { year: 3, semester: 1 });
    assert.deepEqual(nextSemester('certificateNursing', 3, 1), { held: 'last' });
    assert.deepEqual(nextSemester('diplomaExtensionNursing', 2, 1), { held: 'last' });
    assert.deepEqual(nextSemester('diplomaDirectNursing', 3, 1), { year: 3, semester: 2 });
    assert.deepEqual(nextSemester('diplomaDirectNursing', 3, 2), { held: 'last' });
  });

  it('never moves a student whose track or place is not valid', () => {
    assert.deepEqual(nextSemester('nonsense', 1, 1), { held: 'unknown' });
    assert.deepEqual(nextSemester('constructor', 1, 1), { held: 'unknown' });
    assert.deepEqual(nextSemester('certificateNursing', 4, 1), { held: 'unknown' });
    assert.deepEqual(nextSemester('certificateNursing', 3, 2), { held: 'unknown' });
    assert.deepEqual(nextSemester('certificateNursing', '1', 1), { held: 'unknown' });
    assert.deepEqual(nextSemester(undefined, 1, 1), { held: 'unknown' });
  });
});

describe('cron wiring', () => {
  it('the rollover and access cleanup crons are the second and third triggers in wrangler.toml', () => {
    const toml = fs.readFileSync(new URL('../wrangler.toml', import.meta.url), 'utf8');
    const crons = /crons\s*=\s*\[([^\]]*)\]/.exec(toml)[1]
      .split(',').map((c) => c.trim().replace(/"/g, ''));
    assert.deepEqual(
      crons, ['0 3 * * *', ROLLOVER_CRON, ACCESS_CLEANUP_CRON, REMINDER_CRON]);
  });
});
