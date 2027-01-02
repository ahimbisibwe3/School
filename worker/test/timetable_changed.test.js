import { test } from 'node:test';
import assert from 'node:assert/strict';
import { TIMETABLE_TOPIC, timetableChanged } from '../src/timetable_changed.js';

const request = () => new Request('https://x/notifications/timetable-changed', {
  method: 'POST', headers: { Authorization: 'Bearer t' },
});

const tools = (staff, sent) => ({
  verifyIdToken: async () => 'u1',
  read: async () => staff,
  sendSilent: async (_e, topic, data) => { sent.push([topic, data]); return { sent: true }; },
});

test('active staff tell phones to refresh; others cannot', async () => {
  const sent = [];
  await timetableChanged(request(), {}, tools({ status: 'active' }, sent));
  assert.deepEqual(sent, [[TIMETABLE_TOPIC, { refresh: 'timetable' }]]);
  await assert.rejects(timetableChanged(request(), {}, tools(null, sent)));
  await assert.rejects(timetableChanged(request(), {}, tools({ status: 'suspended' }, sent)));
  assert.equal(sent.length, 1);
});
