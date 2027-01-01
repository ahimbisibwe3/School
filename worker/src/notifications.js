import { HttpError } from './common.js';
import { studentLink } from './student_session.js';
import { TOKEN_PATTERN, activeAccount, bearerToken, jsonBody } from './notification_recipients.js';

// Staff and tutors, and also a student or a parent/guardian: they receive the
// suggestion box's private alerts. Never the text of a message.
async function deviceOwner(request, env, tools, what) {
  const token = bearerToken(request);
  const uid = await tools.verifyIdToken(token, env.FIREBASE_PROJECT_ID);
  const sender = await activeAccount(env, uid, tools);
  if (sender) return sender;
  if (tools.verifyIdTokenClaims) {
    const claims = await tools.verifyIdTokenClaims(token, env.FIREBASE_PROJECT_ID);
    if (claims.guardianOf || await studentLink(env, claims.sub, tools.read)) {
      return { uid: claims.sub };
    }
  }
  throw new HttpError(403, `Only active staff, tutors, students or parents can ${what} a device.`);
}

export async function registerNotificationDevice(request, env, tools) {
  const sender = await deviceOwner(request, env, tools, 'register');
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
  const sender = await deviceOwner(request, env, tools, 'unregister');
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
