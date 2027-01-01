import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { activeTutor, holdsTutorRole, readTutor } from '../src/tutor_record.js';
import { notificationRecipients } from '../src/notifications.js';
import { env } from './_notifications_helpers.js';

const docs = (map) => ({ read: async (_env, path) => map[path] ?? null });
const member = (status, roles = ['tutor']) => ({ role: 'staffMember', status, roles, name: 'Tess' });

describe('a tutor is a staff member with the tutor role', () => {
  it('knows the tutor role only on a staffMember', () => {
    assert.equal(holdsTutorRole(member('active')), true);
    assert.equal(holdsTutorRole(member('active', ['nurse'])), false);
    assert.equal(holdsTutorRole({ role: 'registrar', roles: ['tutor'] }), false);
    assert.equal(holdsTutorRole(null), false);
  });

  it('finds an active tutor', async () => {
    const t = docs({ 'staff/a': member('active') });
    assert.equal((await activeTutor(env, t, 'a')).name, 'Tess');
    assert.equal(await activeTutor(env, t, 'nobody'), null);
  });

  it('suspended, terminated and resigned tutors are not active', async () => {
    const t = docs({
      'staff/s': member('suspended'), 'staff/x': member('terminated'),
      'staff/r': { ...member('terminated'), terminationReason: 'resigned' },
    });
    for (const uid of ['s', 'x', 'r']) assert.equal(await activeTutor(env, t, uid), null, uid);
    assert.equal((await readTutor(env, t, 's')).status, 'suspended');
  });

  it('a staff member without the tutor role is not a tutor', async () => {
    const t = docs({ 'staff/p': member('active', ['nurse']) });
    assert.equal(await activeTutor(env, t, 'p'), null);
  });

  it('notification recipients list a tutor once, from the staff record', async () => {
    const tools = {
      verifyIdToken: async () => 'sender-1',
      read: async (_e, path) => (path === 'staff/sender-1' ? { status: 'active', role: 'registrar', name: 'R' } : null),
      query: async () => [{ id: 'tess', status: 'active', name: 'Tess', role: 'staffMember', position: 'Tutor' }],
    };
    const res = await notificationRecipients(
      new Request('https://w.example/x', { headers: { Authorization: 'Bearer t' } }), env, tools);
    const { recipients } = await res.json();
    assert.deepEqual(recipients.map((r) => r.uid), ['tess']);
    assert.equal(recipients[0].role, 'Tutor');
  });
});
