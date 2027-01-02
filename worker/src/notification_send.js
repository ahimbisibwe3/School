import { HttpError } from './common.js';
import { OFFICE_ROLES, REQUEST_ID_PATTERN, activeAccount, jsonBody, senderFor } from './notification_recipients.js';

export async function sendNotification(request, env, tools) {
  const sender = await senderFor(request, env, tools);
  const body = await jsonBody(request);
  const toUid = body?.toUid;
  const title = typeof body?.title === 'string' ? body.title.trim() : '';
  const message = typeof body?.body === 'string' ? body.body.trim() : '';
  const sensitive = body?.sensitive;
  const requestId = body?.requestId;

  if (typeof toUid !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(toUid) ||
      toUid === sender.uid || title.length < 1 || title.length > 100 ||
      message.length < 1 || message.length > 1000 || typeof sensitive !== 'boolean' ||
      typeof requestId !== 'string' || !REQUEST_ID_PATTERN.test(requestId)) {
    throw new HttpError(400, 'Enter a recipient, message, sensitivity, and request id.');
  }

  const recipient = await activeAccount(env, toUid, tools);
  if (!recipient) throw new HttpError(404, 'Recipient is not an active staff member or tutor.');

  if (sender.officeOnly && !OFFICE_ROLES.has(recipient.role)) {
    throw new HttpError(403, 'You can send messages to the Principal, Deputy, Registrar and Bursar.');
  }

  const blocks = await tools.read(env, `user_blocks/${toUid}`);
  if (blocks?.uids?.includes(sender.uid)) {
    throw new HttpError(403, 'This person is not accepting memos from you.');
  }

  const notice = {
    toUid,
    kind: 'direct_message',
    title,
    body: message,
    sensitive,
    fromUid: sender.uid,
    fromName: sender.name,
    createdAt: new Date(),
    readAt: null,
  };
  const created = await tools.createDocument(env, 'notices', requestId, notice);
  if (!created) throw new HttpError(409, 'This memo was already sent.');

  let tokens = [];
  try {
    tokens = await tools.query(env, `/notification_devices/${toUid}`, {
      from: [{ collectionId: 'tokens' }],
    });
  } catch (error) {
    // The in-app notice is durable even if token lookup is temporarily down.
    console.error('Notification device lookup failed', error.message);
    return Response.json({ id: requestId, inAppSaved: true, pushSent: 0 });
  }
  let sent = 0;
  for (const device of tokens) {
    if (typeof device.token !== 'string') continue;
    try {
      const result = await tools.sendPush(env, device.token, {
        id: requestId,
        title,
        body: message,
        sensitive,
        fromName: sender.name,
      });
      if (result.sent) sent++;
      if (result.invalid) {
        await tools.deleteDocument(
          env,
          `notification_devices/${toUid}/tokens/${device.id}`,
        );
      }
    } catch (error) {
      if (error instanceof HttpError && error.status < 500) throw error;
      // The in-app notice is already saved; an FCM outage must not lose it.
      console.error('Notification push delivery failed', error.message);
    }
  }

  return Response.json({ id: requestId, inAppSaved: true, pushSent: sent });
}
