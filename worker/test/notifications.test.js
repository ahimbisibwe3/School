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
  it('creates an in-app notice and passes sensitivity to push delivery', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'bursar', name: 'Bursar' },
      recipient: { type: 'tutor', status: 'active', name: 'Tutor' },
      tokens: [{ id: 'device-1', token: 'fcm-token' }],
    });

    const response = await sendNotification(post(payload()), env, tools);
    const result = await response.json();

    assert.equal(response.status, 200);
    assert.equal(result.inAppSaved, true);
    assert.equal(result.pushSent, 1);
    assert.equal(tools.writes[0].data.kind, 'direct_message');
    assert.equal(tools.writes[0].data.sensitive, true);
    assert.equal(tools.writes[0].data.body, 'Your payment record needs attention.');
    assert.equal(tools.pushes[0].notice.sensitive, true);
  });

  it('rejects senders outside the allowed staff roles', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'staffMember', name: 'Assistant' },
      recipient: { type: 'tutor', status: 'active' },
    });
    await assert.rejects(
      sendNotification(post(payload()), env, tools),
      (error) => error.status === 403,
    );
    assert.equal(tools.writes.length, 0);
  });

  it('rejects inactive recipients and self-notifications', async () => {
    const inactive = toolsFor({
      sender: { status: 'active', role: 'registrar', name: 'Registrar' },
      recipient: { type: 'tutor', status: 'suspended' },
    });
    await assert.rejects(
      sendNotification(post(payload()), env, inactive),
      (error) => error.status === 404,
    );

    const self = toolsFor({
      sender: { status: 'active', role: 'registrar', name: 'Registrar' },
    });
    await assert.rejects(
      sendNotification(post(payload({ toUid: 'sender-1' })), env, self),
      (error) => error.status === 400,
    );
  });

  it('rejects duplicate request IDs rather than duplicating messages', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'principal', name: 'Principal' },
      recipient: { type: 'staff', status: 'active' },
      created: false,
    });
    await assert.rejects(
      sendNotification(post(payload()), env, tools),
      (error) => error.status === 409,
    );
    assert.equal(tools.pushes.length, 0);
  });

  it('registers tokens only for an active account', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'staffMember', name: 'Assistant' },
    });
    const response = await registerNotificationDevice(
      post({ token: 'a'.repeat(60), platform: 'android' }),
      env,
      tools,
    );
    assert.equal(response.status, 200);
    assert.equal(tools.writes[0].path.startsWith('notification_devices/sender-1/tokens/'), true);

    const inactive = toolsFor({
      sender: { status: 'suspended', role: 'registrar', name: 'Old Registrar' },
    });
    await assert.rejects(
      registerNotificationDevice(post({ token: 'a'.repeat(60), platform: 'android' }), env, inactive),
      (error) => error.status === 403,
    );
  });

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
