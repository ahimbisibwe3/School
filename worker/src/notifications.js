import { HttpError } from './common.js';
import { TOKEN_PATTERN, activeAccount, bearerToken, jsonBody } from './notification_recipients.js';

export async function registerNotificationDevice(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const sender = await activeAccount(env, uid, tools);
  if (!sender) throw new HttpError(403, 'Only active staff or tutors can register a device.');
  const body = await jsonBody(request);
  const token = body?.token;
  const platform = body?.platform;
  if (typeof token !== 'string' || !TOKEN_PATTERN.test(token) ||
      !['android', 'ios', 'macos'].includes(platform)) {
    throw new HttpError(400, 'Invalid device registration.');
  }

  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
  const tokenId = [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, '0')).join('');
  await tools.writeDocument(
    env,
    `notification_devices/${sender.uid}/tokens/${tokenId}`,
    { token, platform, updatedAt: new Date() },
  );
  return Response.json({ registered: true });
}

export async function unregisterNotificationDevice(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const sender = await activeAccount(env, uid, tools);
  if (!sender) throw new HttpError(403, 'Only active staff or tutors can unregister a device.');
  const body = await jsonBody(request);
  const token = body?.token;
  if (typeof token !== 'string' || !TOKEN_PATTERN.test(token)) {
    throw new HttpError(400, 'Invalid device registration.');
  }
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
  const tokenId = [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, '0')).join('');
  await tools.deleteDocument(
    env,
    `notification_devices/${sender.uid}/tokens/${tokenId}`,
  );
  return Response.json({ registered: false });
}

export { notificationRecipients } from './notification_recipients.js';
export { sendNotification } from './notification_send.js';
