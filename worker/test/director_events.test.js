import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { directorEvent } from '../src/director_events.js';
import {
  env,
  post,
  toolsFor,
  director,
} from './_director_events_helpers.js';

describe('Director event endpoint', () => {
  it('tells the other active Directors, privately, and no one else', async () => {
    const tools = toolsFor({
      caller: director,
      proposal: { state: 'open', createdBy: 'dir-1', approvals: ['dir-1'] },
    });
    const response = await directorEvent(
      post({ event: 'termination_proposed', proposalId: 'prop1' }), env, tools);
    const result = await response.json();
    assert.equal(result.notified, 1);
    assert.equal(result.pushSent, 1);
    assert.equal(tools.writes.length, 1);
    assert.equal(tools.writes[0].data.toUid, 'dir-2');
    assert.equal(tools.writes[0].data.kind, 'director_event');
    assert.equal(tools.writes[0].data.sensitive, true);
    assert.equal(tools.pushes[0].notice.sensitive, true);
  });

  it('is repeatable without announcing twice', async () => {
    const tools = toolsFor({
      caller: director,
      proposal: { state: 'open', createdBy: 'dir-1', approvals: ['dir-1'] },
      existing: new Set(['dir_termination_proposed_prop1_dir-1_dir-2']),
    });
    const response = await directorEvent(
      post({ event: 'termination_proposed', proposalId: 'prop1' }), env, tools);
    assert.equal((await response.json()).notified, 0);
    assert.equal(tools.pushes.length, 0);
  });

  it('refuses callers who are not active Directors', async () => {
    for (const caller of [
      { status: 'active', role: 'principal', name: 'P' },
      { status: 'suspended', role: 'director', name: 'D' },
      null,
    ]) {
      const tools = toolsFor({ caller, proposal: { state: 'open', createdBy: 'dir-1' } });
      await assert.rejects(
        directorEvent(post({ event: 'termination_proposed', proposalId: 'prop1' }), env, tools),
        (error) => error.status === 403,
      );
      assert.equal(tools.writes.length, 0);
    }
  });

  it('refuses events that did not happen', async () => {
    const cases = [
      ['termination_proposed', { state: 'open', createdBy: 'someone-else' }],
      ['termination_approved', { state: 'open', approvals: ['dir-2'] }],
      ['termination_cancelled', { state: 'open' }],
      ['termination_executed', { state: 'executed' }], // caller is not leading
    ];
    for (const [event, proposal] of cases) {
      const tools = toolsFor({ caller: director, proposal });
      await assert.rejects(
        directorEvent(post({ event, proposalId: 'prop1' }), env, tools),
        (error) => error.status === 409,
      );
      assert.equal(tools.writes.length, 0);
    }
  });

  it('lets the Leading Director announce an executed termination', async () => {
    const tools = toolsFor({
      caller: { ...director, leading: true },
      proposal: { state: 'executed' },
    });
    const response = await directorEvent(
      post({ event: 'termination_executed', proposalId: 'prop1' }), env, tools);
    assert.equal((await response.json()).notified, 1);
  });

  it('rejects unknown events and bad ids', async () => {
    const tools = toolsFor({ caller: director, proposal: { state: 'open' } });
    await assert.rejects(
      directorEvent(post({ event: 'free_text', proposalId: 'prop1' }), env, tools),
      (error) => error.status === 400,
    );
    await assert.rejects(
      directorEvent(post({ event: 'termination_proposed', proposalId: '../x' }), env, tools),
      (error) => error.status === 400,
    );
  });
});
