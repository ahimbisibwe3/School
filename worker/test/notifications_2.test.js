import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { sendPush } from '../src/fcm.js';
import './_notifications_helpers.js';

describe('FCM sensitivity redaction', () => {
  it('sends generic visible text and only the notice ID for a sensitive notice', async () => {
    const originalFetch = globalThis.fetch;
    const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
    let sentMessage;
    globalThis.fetch = async (input, init = {}) => {
      const url = String(input);
      if (url === 'https://oauth2.googleapis.com/token') {
        return Response.json({ access_token: 'oauth-token', expires_in: 3600 });
      }
      if (url.includes('fcm.googleapis.com/v1/projects/')) {
        sentMessage = JSON.parse(init.body).message;
        return Response.json({ name: 'projects/test-project/messages/m1' });
      }
      throw new Error(`Unexpected request: ${url}`);
    };
    try {
      await sendPush({
        FIREBASE_PROJECT_ID: 'test-project',
        FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
          client_email: 'worker@example.com',
          private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
        }),
      }, 'fcm-token', {
        id: 'notice-123',
        title: 'Private fee issue',
        body: 'The detailed account balance is UGX 420000.',
        sensitive: true,
        fromName: 'Bursar',
      });
      assert.equal(sentMessage.notification.title, 'New sensitive message');
      assert.equal(sentMessage.notification.body, 'You have a private message from Bursar. Open CONFIGSCH to view it.');
      assert.deepEqual(sentMessage.data, { noticeId: 'notice-123' });
      assert.equal(JSON.stringify(sentMessage).includes('420000'), false);
      assert.equal(sentMessage.android.priority, 'HIGH');
      assert.equal(sentMessage.android.notification.channel_id, 'configsch_alerts');
    } finally {
      globalThis.fetch = originalFetch;
    }
  });
});
