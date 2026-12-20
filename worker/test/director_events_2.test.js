import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { directorEvent } from '../src/director_events.js';
import {
  env,
  post,
  toolsFor,
  director,
} from './_director_events_helpers.js';

describe('Director leadership events', () => {
  const run = async ({ event, id, caller, record }) => {
    const tools = toolsFor({ caller });
    const read = tools.read;
    tools.read = async (e, path) =>
      (path === 'staff/dir-1' ? read(e, path) : record[path] ?? null);
    const response = await directorEvent(post({ event, proposalId: id }), env, tools);
    return { tools, result: await response.json() };
  };

  it('announces a proposed leader replacement', async () => {
    const { tools, result } = await run({
      event: 'replacement_proposed',
      id: 'r1',
      caller: director,
      record: { 'leader_replacements/r1': { state: 'open', createdBy: 'dir-1' } },
    });
    assert.equal(result.notified, 1);
    assert.equal(tools.writes[0].data.ref.type, 'leader_replacement');
  });

  it('tells each handover apart', async () => {
    const handover = (updatedAt) => run({
      event: 'leader_handed_over',
      id: 'dir-2',
      caller: { ...director, handedTo: 'dir-2', updatedAt },
      record: { 'staff/dir-2': { role: 'director', leading: true } },
    });
    const first = await handover('2026-01-01T00:00:00Z');
    const second = await handover('2026-02-01T00:00:00Z');
    assert.notEqual(first.tools.writes[0].id, second.tools.writes[0].id);
  });

  it('announces a removal only by the leader who made it', async () => {
    const record = { 'staff/dir-9': { role: 'director', status: 'terminated', terminatedBy: 'dir-1' } };
    const ok = await run({ event: 'director_removed', id: 'dir-9', caller: { ...director, leading: true }, record });
    assert.equal(ok.result.notified, 1);
    await assert.rejects(
      run({ event: 'director_removed', id: 'dir-9', caller: director, record }),
      (error) => error.status === 409,
    );
  });

  it('refuses a handover that did not happen', async () => {
    await assert.rejects(
      run({
        event: 'leader_handed_over',
        id: 'dir-2',
        caller: director,
        record: { 'staff/dir-2': { role: 'director', leading: true } },
      }),
      (error) => error.status === 409,
    );
  });
});

describe('Director return and repeat removal', () => {
  const announce = async (event, target) => {
    const tools = toolsFor({ caller: { ...director, leading: true } });
    const read = tools.read;
    tools.read = async (e, path) => (path === 'staff/dir-1' ? read(e, path) : target);
    await directorEvent(post({ event, proposalId: 'dir-9' }), env, tools);
    return tools.writes[0].id;
  };
  const removed = (terminatedAt) =>
    ({ role: 'director', status: 'terminated', terminatedBy: 'dir-1', terminatedAt });

  it('tells a second removal apart from the first', async () => {
    assert.notEqual(
      await announce('director_removed', removed('2026-01-01T00:00:00Z')),
      await announce('director_removed', removed('2026-02-01T00:00:00Z')),
    );
  });

  it('announces a reinstatement', async () => {
    const id = await announce('director_reinstated', {
      role: 'director', status: 'active', reinstatedBy: 'dir-1', reinstatedAt: '2026-03-01T00:00:00Z',
    });
    assert.match(id, /^dir_director_reinstated_dir-9_/);
  });
});
