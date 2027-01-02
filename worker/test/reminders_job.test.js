import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runReminderJob } from '../src/reminders_job.js';

test('a due reminder is pushed once; a dead token is removed', async () => {
  const pushed = [];
  const merged = {};
  const deleted = [];
  const tools = {
    query: async (_e, parent) => (parent
      ? [{ id: 't1', token: 'good' }, { id: 't2', token: 'dead' }]
      : [{ id: 'r1', uid: 'u1', text: 'Call home' }]),
    sendPush: async (_e, token, notice) => {
      pushed.push([token, notice.body]);
      return { invalid: token === 'dead' };
    },
    mergeDocument: async (_e, path, data) => { merged[path] = data; },
    deleteDocument: async (_e, path) => deleted.push(path),
  };
  assert.deepEqual(await runReminderJob({}, tools), { sent: 1 });
  assert.deepEqual(pushed, [['good', 'Call home'], ['dead', 'Call home']]);
  assert.deepEqual(merged['reminders/r1'], { notifyAt: null });
  assert.deepEqual(deleted, ['notification_devices/u1/tokens/t2']);
});
