import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { accessCodeStatus, confirmCode, createOrChangeCode, deviceStatus, listDevices, registerDevice, removeDevice } from '../src/devices.js';
import {
  env,
  DEVICE,
  now,
  toolsFor,
  staff,
  closed,
  post,
  get,
  register,
  failsWith,
} from './_devices_helpers.js';

describe('device list and removal', () => {
  it('lists only the caller\'s devices and marks the current one', async () => {
    const tools = toolsFor({ docs: { ...staff, 'staff/uid-2': { status: 'active', role: 'bursar' } } });
    await register(tools);
    await registerDevice(post({ deviceId: 'second-device-0002', platform: 'windows', name: 'Office PC' }),
      env, tools);
    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-2', auth_time: now() });
    await registerDevice(post({ deviceId: 'third-device-00003', platform: 'android' }), env, tools);

    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-1', auth_time: now() });
    const { devices } = await (await listDevices(get({ 'X-Device-Id': DEVICE }), env, tools)).json();
    assert.equal(devices.length, 2);
    assert.deepEqual(devices.filter((d) => d.current).map((d) => d.name), ['Phone']);
    assert.ok(devices.every((d) => !('deviceKey' in d) && !('uid' in d)));
  });

  it('removes an own device and nobody else\'s', async () => {
    const tools = toolsFor({ docs: { ...staff, 'staff/uid-2': { status: 'active', role: 'bursar' } } });
    await register(tools);
    const id = [...tools.store.keys()].find((p) => p.startsWith('staff_devices/')).split('/')[1];

    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-2', auth_time: now() });
    await failsWith(removeDevice(get(), env, tools, id), 404);
    assert.ok(tools.store.has(`staff_devices/${id}`));

    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-1', auth_time: now() });
    const res = await removeDevice(get(), env, tools, id);
    assert.equal(res.status, 204);
    assert.equal(tools.store.has(`staff_devices/${id}`), false);
    const status = await deviceStatus(post({ deviceId: DEVICE }), env, tools);
    assert.deepEqual(await status.json(), { recognised: false });
  });
});

describe('configuration', () => {
  it('fails safely without ACCESS_CODE_KEY', async () => {
    const original = console.error;
    console.error = () => {};
    try {
      await failsWith(
        deviceStatus(post({ deviceId: DEVICE }), { FIREBASE_PROJECT_ID: 'p' }, toolsFor()), 503);
    } finally {
      console.error = original;
    }
  });
});
