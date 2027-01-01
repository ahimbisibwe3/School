import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { registerDevice } from '../src/devices.js';
import {
  env,
  toolsFor,
  people,
  post,
  cancel,
  failsWith,
  logs,
} from './_recovery_helpers.js';

describe('POST /access-code/cancel', () => {
  const withAccess = (extra = {}) => ({
    ...people,
    'staff/gone-1': { status: 'terminated', role: 'registrar' },
    'access_codes/gone-1': { hash: 'h', confirmed: true },
    'access_attempts/uid_gone-1': { failures: 3 },
    'staff_devices/gone-1_aaa': { uid: 'gone-1', deviceKey: 'aaa' },
    'staff_devices/gone-1_bbb': { uid: 'gone-1', deviceKey: 'bbb' },
    'staff_devices/tutor-1_ccc': { uid: 'tutor-1', deviceKey: 'ccc' },
    'access_codes/tutor-1': { hash: 'k', confirmed: true },
    ...extra,
  });

  it('removes the code, lockout and every device of a terminated account', async () => {
    const tools = toolsFor(withAccess());
    const body = await (await cancel(tools, 'gone-1')).json();
    assert.deepEqual(body, { cancelled: true, devices: 2 });
    for (const p of ['access_codes/gone-1', 'access_attempts/uid_gone-1',
      'staff_devices/gone-1_aaa', 'staff_devices/gone-1_bbb']) {
      assert.equal(tools.store.has(p), false, p);
    }
  });

  it('leaves everyone else untouched', async () => {
    const tools = toolsFor(withAccess());
    await cancel(tools, 'gone-1');
    assert.ok(tools.store.has('staff_devices/tutor-1_ccc'));
    assert.ok(tools.store.has('access_codes/tutor-1'));
  });

  it('works for a suspended tutor', async () => {
    const tools = toolsFor(withAccess({
      'staff/tutor-2': { role: 'staffMember', roles: ['tutor'], status: 'suspended' },
      'staff_devices/tutor-2_ddd': { uid: 'tutor-2', deviceKey: 'ddd' },
    }));
    const body = await (await cancel(tools, 'tutor-2')).json();
    assert.equal(body.devices, 1);
  });

  it('refuses an account that is still active', async () => {
    const tools = toolsFor(withAccess());
    await failsWith(cancel(tools, 'tutor-1'), 409);
    assert.ok(tools.store.has('staff_devices/tutor-1_ccc'));
    assert.ok(tools.store.has('access_codes/tutor-1'));
  });

  it('follows the same who-may rules as issuing', async () => {
    const docs = withAccess({ 'staff/gone-principal': { status: 'suspended', role: 'principal' } });
    await failsWith(cancel(toolsFor(docs, 'registrar-1'), 'gone-1'), 403);
    await failsWith(cancel(toolsFor(docs, 'tutor-1'), 'gone-1'), 403);
    await failsWith(cancel(toolsFor(docs, 'deputy-1'), 'gone-principal'), 403);
    await cancel(toolsFor(docs, 'leading-1'), 'gone-principal');
    await cancel(toolsFor(docs, 'deputy-1'), 'gone-1');
  });

  it('records the cancellation', async () => {
    const tools = toolsFor(withAccess());
    await cancel(tools, 'gone-1');
    const [entry] = logs(tools);
    assert.deepEqual(
      [entry.kind, entry.byUid, entry.forUid, entry.devices],
      ['cancelled', 'principal-1', 'gone-1', 2],
    );
  });

  it('can be repeated', async () => {
    const tools = toolsFor(withAccess());
    await cancel(tools, 'gone-1');
    const again = await (await cancel(tools, 'gone-1')).json();
    assert.equal(again.devices, 0);
  });

  it('refuses unknown people', async () => {
    await failsWith(cancel(toolsFor(withAccess()), 'nobody-1'), 404);
  });

  it('leaves a terminated account unable to use the device endpoints', async () => {
    const tools = toolsFor(withAccess(), 'gone-1');
    await assert.rejects(
      registerDevice(
        post('/device/register', { deviceId: 'old-phone-device-1', platform: 'android' }),
        env, tools),
      (e) => e.status === 403);
  });
});
