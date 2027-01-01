import { HttpError } from './common.js';

export const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

export const SENIORS = ['principal', 'registrar', 'bursar'];

export async function jsonBody(request) {
  const text = await request.text();
  if (text.length > 2000) throw new HttpError(413, 'Request is too large.');
  try {
    return JSON.parse(text);
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
}

export const stamp = (value) =>
  value ? `_${new Date(value).toISOString().replace(/[^0-9]/g, '')}` : '';

export async function activeStaff(env, tools, roles) {
  const all = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  return all.filter((a) => a.status === 'active' && roles.includes(a.role));
}

// Saves the in-app notice first, then pushes. Fixed ids make repeats harmless.
export async function deliver(env, tools, id, notice) {
  const created = await tools.createDocument(env, 'notices', id, {
    ...notice, createdAt: new Date(), readAt: null,
  });
  if (!created) return 0;
  let sent = 0;
  try {
    const devices = await tools.query(env, `/notification_devices/${notice.toUid}`, {
      from: [{ collectionId: 'tokens' }],
    });
    for (const device of devices) {
      if (typeof device.token !== 'string') continue;
      const result = await tools.sendPush(env, device.token, { ...notice, id });
      if (result.sent) sent++;
      if (result.invalid) {
        await tools.deleteDocument(
          env, `notification_devices/${notice.toUid}/tokens/${device.id}`);
      }
    }
  } catch (error) {
    console.error('Approval push failed', error.message);
  }
  return sent;
}
