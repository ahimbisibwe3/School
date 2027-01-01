import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { sendNotification, registerNotificationDevice } from '../src/notifications.js';
import {
  env,
  post,
  toolsFor,
  payload,
} from './_notifications_helpers.js';

describe('Worker notification endpoint', () => {
  it('lets staff with a position message the office, and only the office', async () => {
    const nurse = { status: 'active', role: 'staffMember', position: 'Nurse', name: 'Nurse' };
    const toBursar = toolsFor({ sender: nurse, recipient: { type: 'staff', status: 'active', role: 'bursar', name: 'Bursar' } });
    const sent = await sendNotification(post(payload()), env, toBursar);
    assert.equal(sent.status, 200);
    assert.equal(toBursar.writes[0].data.fromName, 'Nurse');

    const toCook = toolsFor({ sender: nurse, recipient: { type: 'staff', status: 'active', role: 'staffMember', name: 'Cook' } });
    await assert.rejects(
      sendNotification(post(payload()), env, toCook),
      (error) => error.status === 403,
    );
    assert.equal(toCook.writes.length, 0);
  });
});
