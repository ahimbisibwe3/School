import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { notificationRecipients } from '../src/notifications.js';
import { env } from './_notifications_helpers.js';

const get = (token = 'firebase-id-token') => new Request(
  'https://worker.example/notifications/recipients',
  { headers: token ? { Authorization: `Bearer ${token}` } : {} },
);

// The caller is staff/sender-1 unless told otherwise.
function toolsFor({ sender, staff = [], tutors = [], callerUid = 'sender-1' } = {}) {
  return {
    verifyIdToken: async () => callerUid,
    read: async (_env, path) => (path === `staff/${callerUid}` ? sender || null : null),
    query: async (_env, _sql, spec) => (
      spec.from[0].collectionId === 'staff' ? staff : tutors
    ),
  };
}

const registrar = { status: 'active', role: 'registrar', name: 'Registrar' };

describe('Worker notification recipients', () => {
  it('lists active staff and tutors but leaves the sender out', async () => {
    const tools = toolsFor({
      sender: registrar,
      staff: [
        { id: 'sender-1', status: 'active', name: 'Registrar', role: 'registrar' },
        { id: 'staff-2', status: 'active', name: 'Bursar', position: 'Bursar' },
        { id: 'staff-3', status: 'suspended', name: 'Gone' },
      ],
      tutors: [
        { id: 'tutor-1', status: 'active', name: 'Tutor One' },
        { id: 'tutor-2', status: 'suspended', name: 'Tutor Two' },
      ],
    });

    const response = await notificationRecipients(get(), env, tools);
    const { recipients } = await response.json();

    assert.equal(response.status, 200);
    assert.deepEqual(recipients.map((r) => r.uid), ['staff-2', 'tutor-1']);
    assert.equal(recipients.some((r) => r.uid === 'sender-1'), false);
  });

  it('leaves a tutor out of their own list too', async () => {
    const tools = toolsFor({
      callerUid: 'tutor-1',
      staff: [{ id: 'staff-2', status: 'active', name: 'Bursar', role: 'bursar' }],
      tutors: [
        { id: 'tutor-1', status: 'active', name: 'Tutor One' },
        { id: 'tutor-3', status: 'active', name: 'Tutor Three' },
      ],
    });
    tools.read = async (_env, path) => (
      path === 'tutors/tutor-1' ? { status: 'active', name: 'Tutor One' } : null
    );

    const response = await notificationRecipients(get(), env, tools);
    const { recipients } = await response.json();

    assert.deepEqual(recipients.map((r) => r.uid), ['staff-2', 'tutor-3']);
  });

  it('returns an empty list when the sender is the only active account', async () => {
    const tools = toolsFor({
      sender: registrar,
      staff: [{ id: 'sender-1', status: 'active', name: 'Registrar', role: 'registrar' }],
    });
    const response = await notificationRecipients(get(), env, tools);
    assert.deepEqual((await response.json()).recipients, []);
  });

  it('refuses callers who may not send notifications', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'director', name: 'Director' },
      staff: [{ id: 'staff-2', status: 'active', name: 'Bursar' }],
    });
    await assert.rejects(
      notificationRecipients(get(), env, tools),
      (error) => error.status === 403,
    );
  });

  it('requires a bearer token', async () => {
    await assert.rejects(
      notificationRecipients(get(null), env, toolsFor({ sender: registrar })),
      (error) => error.status === 401,
    );
  });

  it('lets staff with a position see only the office, not tutors or each other', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'staffMember', name: 'Nurse' },
      staff: [
        { id: 'sender-1', status: 'active', name: 'Nurse', role: 'staffMember', position: 'Nurse' },
        { id: 'p-1', status: 'active', name: 'Principal', role: 'principal' },
        { id: 'd-1', status: 'active', name: 'Deputy', role: 'deputyPrincipal' },
        { id: 'r-1', status: 'active', name: 'Registrar', role: 'registrar' },
        { id: 'b-1', status: 'active', name: 'Bursar', role: 'bursar' },
        { id: 'c-1', status: 'active', name: 'Cook', role: 'staffMember', position: 'Cook' },
      ],
      tutors: [{ id: 'tutor-1', status: 'active', name: 'Tutor One' }],
    });

    const { recipients } = await (await notificationRecipients(get(), env, tools)).json();

    assert.deepEqual(recipients.map((r) => r.uid), ['p-1', 'd-1', 'r-1', 'b-1']);
  });

  it('lets an assistant see everyone, so a reply needs no approval', async () => {
    const tools = toolsFor({
      sender: { status: 'active', role: 'staffMember', roles: ['bursarAssistant'], name: 'Clerk' },
      staff: [
        { id: 'sender-1', status: 'active', name: 'Clerk', role: 'staffMember' },
        { id: 'n-1', status: 'active', name: 'Nurse', role: 'staffMember', position: 'Nurse' },
      ],
      tutors: [{ id: 'tutor-1', status: 'active', name: 'Tutor One' }],
    });
    const { recipients } = await (await notificationRecipients(get(), env, tools)).json();
    assert.deepEqual(recipients.map((r) => r.uid), ['n-1', 'tutor-1']);
  });
});
