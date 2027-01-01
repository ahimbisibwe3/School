import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { runTrashJob } from '../src/trash.js';
import {
  env,
  at,
  fake,
} from './_trash_helpers.js';

describe('Trash job', () => {
  const semester = { endsOn: '2026-12-20' };
  it('a failed delete records nothing, so the next run retries', async () => {
    const broken = fake({ semester, trash: 2, failDelete: true });
    await assert.rejects(runTrashJob(env, broken.tools, at('2026-12-21T03:00:00Z')));
    assert.equal(broken.state.notices.size, 0);
    assert.equal(broken.state.semester.cleanedFor, undefined);
    const ok = fake({ semester, trash: 2 });
    assert.equal((await runTrashJob(env, ok.tools, at('2026-12-22T03:00:00Z'))).action, 'cleaned');
  });
  it('still cleans when no registrar is active, without notices', async () => {
    const { state, tools } = fake({ semester, trash: 2, staff: [{ id: 'reg2', role: 'registrar', status: 'suspended' }] });
    assert.deepEqual(await runTrashJob(env, tools, at('2026-12-21T03:00:00Z')), { action: 'cleaned', removed: 2 });
    assert.equal(state.notices.size, 0);
  });
  it('a repeated notice id is not an error', async () => {
    const { state, tools } = fake({ semester, trash: 1 });
    state.notices.set('trash_cleaned_2026-12-20_reg1', { old: true });
    assert.deepEqual(await runTrashJob(env, tools, at('2026-12-21T03:00:00Z')), { action: 'cleaned', removed: 1 });
    assert.deepEqual(state.notices.get('trash_cleaned_2026-12-20_reg1'), { old: true });
  });
});
