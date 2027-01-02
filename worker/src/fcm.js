import { HttpError } from './common.js';
import { serviceToken } from './service_account.js';

const MESSAGING_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

// What the phone shows. Anyone with the app's Firebase settings can follow a
// topic, so a topic push never carries the notice's own words or sender: the
// app loads those after sign-in.
function shown(to, notice) {
  if (typeof to !== 'string') return { title: 'New notice', body: 'Open the app to read it.' };
  if (!notice.sensitive) return { title: notice.title, body: notice.body };
  return {
    title: 'New sensitive message',
    body: `You have a private message from ${notice.fromName}. Open CONFIGSCH to view it.`,
  };
}

export async function sendPush(env, to, notice) {
  const target = typeof to === 'string' ? { token: to } : { topic: to.topic };
  const accessToken = await serviceToken(env, MESSAGING_SCOPE);
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          ...target,
          notification: shown(to, notice),
          // Never put message text in the data payload. The app fetches the
          // recipient-only Firestore notice after the user opens the alert.
          data: { noticeId: notice.id, ...notice.data },
          // High priority so Android delivers promptly, even in Doze mode.
          // The channel is created by MainActivity.kt; keep the id in step.
          android: {
            priority: 'HIGH',
            notification: { channel_id: 'school_alerts' },
          },
        },
      }),
    },
  );
  if (response.ok) return { sent: true, invalid: false };

  const failure = await response.json().catch(() => ({}));
  const errorCodes = (failure.error?.details || [])
    .map((detail) => detail.errorCode)
    .filter(Boolean);
  const invalid = failure.error?.status === 'UNREGISTERED' ||
    errorCodes.includes('UNREGISTERED');
  if (!invalid && response.status >= 500) {
    throw new HttpError(503, 'Push service is temporarily unavailable.');
  }
  return { sent: false, invalid };
}

// A data-only push to a topic: nothing is shown; the app acts on it.
export async function sendSilent(env, topic, data) {
  const accessToken = await serviceToken(env, MESSAGING_SCOPE);
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ message: { topic, data } }),
    },
  );
  return { sent: response.ok };
}
