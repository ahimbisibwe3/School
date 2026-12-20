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

describe('access code endpoints', () => {
  it('create the first code without a recent password check', async () => {
    const tools = toolsFor({ docs: staff, claims: { auth_time: now() - 86400 } });
    const { code } = await (await createOrChangeCode(post({}), env, tools)).json();
    assert.match(code, /^[2-9A-HJ-NP-Z]{12}$/);
  });

  it('never store the code in the clear', async () => {
    const tools = toolsFor({ docs: staff });
    const { code } = await (await createOrChangeCode(post({}), env, tools)).json();
    assert.ok(!JSON.stringify(tools.store.get('access_codes/uid-1')).includes(code));
  });

  it('replace an unconfirmed code without a password check', async () => {
    const tools = toolsFor({ docs: staff });
    await createOrChangeCode(post({}), env, tools);
    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-1', auth_time: now() - 86400 });
    assert.ok((await (await createOrChangeCode(post({}), env, tools)).json()).code);
  });

  it('change a confirmed code only after a recent password entry', async () => {
    const tools = toolsFor({ docs: staff });
    await createOrChangeCode(post({}), env, tools);
    await confirmCode(post({}), env, tools);
    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-1', auth_time: now() - 3600 });
    await failsWith(createOrChangeCode(post({}), env, tools), 403);
    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-1', auth_time: now() - 30 });
    assert.ok((await (await createOrChangeCode(post({}), env, tools)).json()).code);
  });

  it('a changed code replaces the old one', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    const old = (await (await createOrChangeCode(post({}), env, tools)).json()).code;
    await confirmCode(post({}), env, tools);
    await createOrChangeCode(post({}), env, tools);
    await failsWith(register(tools, { code: old }), 403);
  });

  it('report whether a code exists and was confirmed', async () => {
    const tools = toolsFor({ docs: staff });
    const status = async () => (await accessCodeStatus(get(), env, tools)).json();
    assert.deepEqual(await status(), { exists: false, confirmed: false });
    await createOrChangeCode(post({}), env, tools);
    assert.deepEqual(await status(), { exists: true, confirmed: false });
    await confirmCode(post({}), env, tools);
    assert.deepEqual(await status(), { exists: true, confirmed: true });
  });

  it('a new code after use needs confirming again', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    const code = (await (await createOrChangeCode(post({}), env, tools)).json()).code;
    await confirmCode(post({}), env, tools);
    await register(tools, { code });
    assert.equal(tools.store.get('access_codes/uid-1').confirmed, false);
  });

  it('cannot confirm a code that does not exist', async () => {
    await failsWith(confirmCode(post({}), env, toolsFor({ docs: staff })), 404);
  });
});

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
