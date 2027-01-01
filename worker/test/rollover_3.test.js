import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { runRolloverJob } from '../src/rollover.js';
import {
  env,
  day,
  fake,
} from './_rollover_helpers.js';

describe('Calendar reminder', () => {
  const ended = { startsOn: '2026-08-03', endsOn: '2026-12-18', cleanedFor: '2026-12-18' };

  it('reminds the Registrar daily once the semester has ended and the next dates are missing', async () => {
    const f = fake({ semester: ended });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2026-12-17')), { action: 'none' });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2026-12-18')), { action: 'reminded' });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2026-12-18')), { action: 'reminded' });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2026-12-19')), { action: 'reminded' });
    assert.deepEqual([...f.state.notices.keys()].sort(), [
      'calendar_missing_2026-12-18_reg1',
      'calendar_missing_2026-12-19_reg1',
    ]);
  });

  it('also reminds when only one of the next dates is set', async () => {
    const f = fake({ semester: { ...ended, nextStartsOn: '2027-01-11' } });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2026-12-20')), { action: 'reminded' });
  });

  it('stops once both next dates are set, and never before the semester has ended', async () => {
    const both = fake({ semester: { ...ended, nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28' } });
    assert.deepEqual(await runRolloverJob(env, both.tools, day('2026-12-20')), { action: 'none' });
    const none = fake({ semester: { startsOn: '2026-08-03' } });
    assert.deepEqual(await runRolloverJob(env, none.tools, day('2026-12-20')), { action: 'none' });
  });
});
