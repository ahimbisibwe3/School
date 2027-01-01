import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { directorEvent } from '../src/director_events.js';
import {
  env,
  post,
  toolsFor,
  director,
} from './_director_events_helpers.js';
import { principal, deputy, run } from './_director_events_3_shared.js';

describe('Director notices about unanimous terminations', () => {
  it('announces a proposal only to the Director who made it', async () => {
    const record = { 'staff_terminations/t1': { state: 'open', createdBy: 'dir-1', approvals: ['dir-1'] } };
    const { tools, result } = await run({
      event: 'staffterm_proposed', id: 't1', caller: director, record,
    });
    assert.equal(result.notified, 1);
    assert.equal(tools.writes[0].data.ref.type, 'staff_termination');
    await assert.rejects(
      run({
        event: 'staffterm_proposed', id: 't1', caller: director,
        record: { 'staff_terminations/t1': { state: 'open', createdBy: 'dir-2' } },
      }),
      (error) => error.status === 409,
    );
  });

  it('announces a completed termination only for the Leading Director', async () => {
    const record = { 'staff_terminations/t1': { state: 'executed', createdBy: 'dir-1' } };
    await assert.rejects(
      run({ event: 'staffterm_executed', id: 't1', caller: director, record }),
      (error) => error.status === 409,
    );
    const ok = await run({
      event: 'staffterm_executed', id: 't1', caller: { ...director, leading: true }, record,
    });
    assert.equal(ok.result.notified, 1);
  });
});
