// Part of suggestions.js: split out so each file stays short. suggestions.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { MAX_BODY, clean } from './suggestions_common.js';
import { handler } from './suggestions_recipients.js';

export async function staffReply(request, env, tools, id) {
  const { uid, s } = await handler(request, env, tools, id);
  if (s.status === 'withdrawn') throw new HttpError(409, 'This was withdrawn.');
  const text = clean((await jsonBody(request)).body, MAX_BODY);
  if (!text || text.length > MAX_BODY) throw new HttpError(400, 'Write a reply.');
  const staff = await tools.read(env, `staff/${uid}`);
  const now = new Date();
  await tools.createDocument(env, `suggestions/${id}/replies`, crypto.randomUUID(), {
    fromKind: 'staff', fromName: staff?.name || 'The school', body: text, createdAt: now,
  });
  await tools.writeDocument(env, `suggestions/${id}`, {
    ...s, status: s.status === 'open' ? 'seen' : s.status,
    lastMessageAt: now, lastReplyAt: now,
  });
  // A notice would have to be readable in the app; the reply is told by a
  // private push (no text, no names) and a banner when the person next looks.
  try {
    await deliverPrivatePush(env, tools, s.fromUid);
  } catch (error) {
    console.error('Suggestion reply push failed', error.message);
  }
  return Response.json({ ok: true });
}

export async function setStatus(request, env, tools, id) {
  const { s } = await handler(request, env, tools, id);
  const status = (await jsonBody(request)).status;
  if (!['seen', 'resolved'].includes(status) || s.status === 'withdrawn') {
    throw new HttpError(400, 'Choose seen or resolved.');
  }
  await tools.writeDocument(env, `suggestions/${id}`, { ...s, status });
  return Response.json({ ok: true });
}

// Always the generic "private message" alert: it never carries text.
async function deliverPrivatePush(env, tools, uid) {
  const devices = await tools.query(env, `/notification_devices/${uid}`, {
    from: [{ collectionId: 'tokens' }],
  });
  for (const device of devices) {
    if (typeof device.token !== 'string') continue;
    const result = await tools.sendPush(env, device.token, {
      id: `sugpush_${uid}`, title: '', body: '', sensitive: true, fromName: 'the school',
    });
    if (result.invalid) {
      await tools.deleteDocument(env, `notification_devices/${uid}/tokens/${device.id}`);
    }
  }
}
