import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { test } from 'node:test';
import { sendPush } from '../src/fcm.js';

const { privateKey } = generateKeyPairSync('rsa', {
  modulusLength: 2048,
  privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  publicKeyEncoding: { type: 'spki', format: 'pem' },
});
const env = {
  FIREBASE_PROJECT_ID: 'demo',
  FIREBASE_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'a@b.test', private_key: privateKey }),
};
const notice = { id: 'n1', title: 'Clinic result', body: 'Private words', sensitive: false, fromName: 'Nurse Jane' };

async function sent(to) {
  const real = globalThis.fetch;
  let message;
  globalThis.fetch = async (url, init) => {
    if (String(url).includes('fcm.googleapis.com')) {
      message = JSON.parse(init.body).message;
      return Response.json({});
    }
    return Response.json({ access_token: 't', expires_in: 3600 });
  };
  try {
    await sendPush(env, to, notice);
  } finally {
    globalThis.fetch = real;
  }
  return message;
}

test('a topic push carries none of the notice text or the sender', async () => {
  const message = await sent({ topic: 'school_all' });
  assert.equal(message.topic, 'school_all');
  assert.doesNotMatch(JSON.stringify(message), /Clinic|Private words|Nurse/);
});

test('a push to one registered device still shows the text', async () => {
  const message = await sent('device-token');
  assert.deepEqual(message.notification, { title: 'Clinic result', body: 'Private words' });
});
