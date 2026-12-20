import assert from 'node:assert/strict';
import { sendPush } from '../src/fcm.js';

const env = { FIREBASE_PROJECT_ID: 'test-project' };

const post = (body, token = 'firebase-id-token') => new Request(
  'https://worker.example/notifications',
  {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  },
);

function toolsFor({ sender, recipient, tokens = [], created = true } = {}) {
  const writes = [];
  const pushes = [];
  const deleted = [];
  return {
    writes,
    pushes,
    deleted,
    verifyIdToken: async (token, project) => {
      assert.equal(token, 'firebase-id-token');
      assert.equal(project, env.FIREBASE_PROJECT_ID);
      return 'sender-1';
    },
    read: async (_env, path) => {
      if (path === 'staff/sender-1') return sender || null;
      if (path === 'tutors/sender-1') return null;
      if (path === 'staff/recipient-1') return recipient?.type === 'staff' ? recipient : null;
      if (path === 'tutors/recipient-1') return recipient?.type === 'tutor' ? recipient : null;
      return null;
    },
    createDocument: async (_env, collection, id, data) => {
      writes.push({ collection, id, data });
      return created;
    },
    writeDocument: async (_env, path, data) => writes.push({ path, data }),
    deleteDocument: async (_env, path) => deleted.push(path),
    query: async () => tokens,
    sendPush: async (_env, token, notice) => {
      pushes.push({ token, notice });
      return { sent: true, invalid: false };
    },
  };
}

const payload = (overrides = {}) => ({
  requestId: 'request_12345678901234567890',
  toUid: 'recipient-1',
  title: 'Fee review',
  body: 'Your payment record needs attention.',
  sensitive: true,
  ...overrides,
});

export {
  env,
  post,
  toolsFor,
  payload,
};
