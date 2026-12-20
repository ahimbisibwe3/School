import { DEVICE_ROWS } from './recovery_helpers.js';

// Daily backstop for cancelAccess, in case the app could not reach the Worker
// when someone was suspended or terminated: clears the codes and devices of
// every suspended or terminated staff member and tutor. A handful of
// subrequests however many accounts there are.
export async function runAccessCleanup(env, tools) {
  const inactive = new Set();
  for (const collectionId of ['staff', 'tutors']) {
    const rows = await tools.query(env, '', {
      from: [{ collectionId }],
      where: {
        fieldFilter: {
          field: { fieldPath: 'status' },
          op: 'IN',
          value: {
            arrayValue: { values: [{ stringValue: 'suspended' }, { stringValue: 'terminated' }] },
          },
        },
      },
      limit: 1000,
    });
    for (const row of rows) inactive.add(row.id);
  }
  if (inactive.size === 0) return { accounts: 0, devices: 0 };

  const devices = await tools.query(env, '', {
    from: [{ collectionId: 'staff_devices' }],
    limit: DEVICE_ROWS,
  });
  const paths = devices
    .filter((d) => inactive.has(d.uid))
    .map((d) => `staff_devices/${d.id}`);
  for (const uid of inactive) {
    paths.push(`access_codes/${uid}`, `access_attempts/uid_${uid}`);
  }
  await tools.deleteDocuments(env, paths);
  return { accounts: inactive.size, devices: paths.filter((p) => p.startsWith('staff_devices/')).length };
}
