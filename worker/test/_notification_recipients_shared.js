import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { notificationRecipients } from '../src/notifications.js';
import { env } from './_notifications_helpers.js';

export const get = (token = 'firebase-id-token') => new Request(
  'https://worker.example/notifications/recipients',
  { headers: token ? { Authorization: `Bearer ${token}` } : {} },
);

// The caller is staff/sender-1 unless told otherwise.
export function toolsFor({ sender, staff = [], callerUid = 'sender-1' } = {}) {
  return {
    verifyIdToken: async () => callerUid,
    read: async (_env, path) => (path === `staff/${callerUid}` ? sender || null : null),
    query: async () => staff,
  };
}

export const registrar = { status: 'active', role: 'registrar', name: 'Registrar' };
