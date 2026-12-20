import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { ANY_DEVICE, byDeviceKey, signedInUid } from './account_kind.js';

// Clears the device, and the type of the accounts used on it that hold no
// real record: a waiting application or tutor registration made by mistake is
// removed. Approved staff, tutors and linked students keep their type.
export async function resetDevice(request, env, tools) {
  const uid = await signedInUid(request, env, tools);
  const admin = await tools.read(env, `staff/${uid}`);
  if (admin?.status !== 'active' || ![...ANY_DEVICE, 'registrar'].includes(admin.role)) {
    throw new HttpError(403, 'You cannot reset devices.');
  }
  const body = await jsonBody(request);
  const code = String(body.deviceCode ?? '').replace(/\s/g, '').toUpperCase();
  if (!/^[0-9A-F]{8}$/.test(code)) throw new HttpError(400, 'Enter the 8 character device code.');

  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'device_kinds' }],
    where: { fieldFilter: { field: { fieldPath: 'code' }, op: 'EQUAL', value: { stringValue: code } } },
    limit: 2,
  });
  if (rows.length !== 1) throw new HttpError(404, 'No registered device has that code.');
  const [device] = rows;
  if (admin.role === 'registrar' && device.kind !== 'student') {
    throw new HttpError(403, 'The Registrar can reset student devices only.');
  }

  for (const used of device.uids ?? []) {
    const staff = await tools.read(env, `staff/${used}`);
    const tutor = await tools.read(env, `tutors/${used}`);
    const link = await tools.read(env, `student_links/${used}`);
    if (staff || link || (tutor && tutor.status !== 'pending')) continue;
    if (tutor) await tools.deleteDocument(env, `tutors/${used}`);
    await tools.deleteDocument(env, `staff_applications/${used}`);
    await tools.deleteDocument(env, `account_kinds/${used}`);
  }
  if (device.kind === 'staff') {
    for (const row of await tools.query(env, '', byDeviceKey(device.id))) {
      await tools.deleteDocument(env, `staff_devices/${row.id}`);
    }
  }
  await tools.deleteDocument(env, `device_kinds/${device.id}`);
  console.log(`device ${code} (${device.kind}) reset by ${uid}`);
  return Response.json({ reset: true });
}
