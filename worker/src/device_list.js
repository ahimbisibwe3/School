// Staff devices and personal access codes: listing and removing devices.
//
// Collections, written and read by this Worker only (the default-deny rule
// blocks apps):
//   access_codes/{uid}              keyed hash of the code, confirmed flag
//   staff_devices/{uid}_{deviceKey} one remembered device
//   access_attempts/{key}           failed code attempts and lockout
//
// Secret: ACCESS_CODE_KEY (`wrangler secret put ACCESS_CODE_KEY`). It keys
// every hash, so a leaked database alone cannot be used to guess codes or
// recognise devices.

import { HttpError } from './common.js';
import { DEVICE_ID_PATTERN, keyedHash, signedInAccount } from './device_common.js';

// GET /devices (signed in): the person's remembered devices. Pass the current
// device in `X-Device-Id` to have it marked.
export async function listDevices(request, env, tools) {
  const account = await signedInAccount(request, env, tools);
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'staff_devices' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'uid' },
        op: 'EQUAL',
        value: { stringValue: account.uid },
      },
    },
    limit: 50,
  });
  const header = request.headers.get('X-Device-Id') || '';
  const currentKey = DEVICE_ID_PATTERN.test(header)
    ? await keyedHash(env, 'device', header) : null;
  return Response.json({
    devices: rows.map((d) => ({
      id: d.id,
      name: d.name || 'Device',
      platform: d.platform,
      createdAt: d.createdAt || null,
      lastSeenAt: d.lastSeenAt || null,
      current: currentKey !== null && d.deviceKey === currentKey,
    })),
  });
}

// DELETE /device/{id} (signed in): removes one of the person's own devices.
export async function removeDevice(request, env, tools, id) {
  const account = await signedInAccount(request, env, tools);
  if (!id.startsWith(`${account.uid}_`) || id.includes('/')) {
    throw new HttpError(404, 'Device not found.');
  }
  await tools.deleteDocument(env, `staff_devices/${id}`);
  return new Response(null, { status: 204 });
}
