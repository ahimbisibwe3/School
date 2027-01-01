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

describe('Director notices about suspensions', () => {
  const suspended = {
    'staff/stf-1': { role: 'staffMember', status: 'suspended', updatedBy: 'dir-1', name: 'Askari One' },
  };

  it('tells the Directors when the Principal suspends staff', async () => {
    const { tools, result } = await run({
      event: 'staff_suspended', id: 'stf-1', caller: principal, record: suspended,
    });
    // The fixture lists dir-1 (the sender's uid) and dir-2 as active Directors,
    // and dir-3 as suspended: only dir-2 is told.
    assert.equal(result.notified, 1);
    assert.equal(tools.writes[0].data.title, 'Staff member suspended');
    assert.match(tools.writes[0].data.body, /Askari One/);
  });

  it('works the same for the Deputy', async () => {
    const { result } = await run({
      event: 'staff_suspended', id: 'stf-1', caller: deputy, record: suspended,
    });
    assert.equal(result.notified, 1);
  });

  it('refuses when nobody was suspended, or someone else did it', async () => {
    await assert.rejects(
      run({
        event: 'staff_suspended', id: 'stf-1', caller: principal,
        record: { 'staff/stf-1': { role: 'staffMember', status: 'active', updatedBy: 'dir-1' } },
      }),
      (error) => error.status === 409,
    );
    await assert.rejects(
      run({
        event: 'staff_suspended', id: 'stf-1', caller: principal,
        record: { 'staff/stf-1': { role: 'staffMember', status: 'suspended', updatedBy: 'someone-else' } },
      }),
      (error) => error.status === 409,
    );
  });

  it('is not for the Deputy, Principal or Directors as the person suspended', async () => {
    await assert.rejects(
      run({
        event: 'staff_suspended', id: 'dep-1', caller: principal,
        record: { 'staff/dep-1': { role: 'deputyPrincipal', status: 'suspended', updatedBy: 'dir-1' } },
      }),
      (error) => error.status === 409,
    );
  });

  it('keeps the Principal and the Deputy to this one event', async () => {
    await assert.rejects(
      run({
        event: 'termination_proposed', id: 'prop1', caller: principal,
        record: { 'principal_terminations/prop1': { state: 'open', createdBy: 'dir-1' } },
      }),
      (error) => error.status === 403,
    );
  });

  it('keeps other staff out altogether', async () => {
    await assert.rejects(
      run({
        event: 'staff_suspended', id: 'stf-1',
        caller: { status: 'active', role: 'staffMember', name: 'Askari' }, record: suspended,
      }),
      (error) => error.status === 403,
    );
  });
});
