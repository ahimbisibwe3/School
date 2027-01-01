import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { cleanCode, deviceStatus, newCode } from '../src/devices.js';
import {
  env,
  DEVICE,
  toolsFor,
  staff,
  post,
  register,
  failsWith,
} from './_devices_helpers.js';

describe('access codes', () => {
  it('are 12 characters without look-alikes', () => {
    for (let i = 0; i < 200; i++) assert.match(newCode(), /^[2-9A-HJ-NP-Z]{12}$/);
  });

  it('accept spaces, dashes and lower case when typed', () => {
    assert.equal(cleanCode(' abcd-efgh jklm '), 'ABCDEFGHJKLM');
  });
});

describe('POST /device/status', () => {
  it('says unknown devices are not recognised', async () => {
    const res = await deviceStatus(post({ deviceId: DEVICE }), env, toolsFor());
    assert.deepEqual(await res.json(), { recognised: false });
  });

  it('recognises a registered device without sign-in', async () => {
    const tools = toolsFor({ docs: staff });
    await register(tools);
    const res = await deviceStatus(post({ deviceId: DEVICE }), env, tools);
    assert.deepEqual(await res.json(), { recognised: true });
    const other = await deviceStatus(post({ deviceId: 'some-other-device' }), env, tools);
    assert.deepEqual(await other.json(), { recognised: false });
  });

  it('rejects a missing or malformed device id', async () => {
    await failsWith(deviceStatus(post({}), env, toolsFor()), 400);
    await failsWith(deviceStatus(post({ deviceId: 'x y' }), env, toolsFor()), 400);
  });

  it('stores only a keyed hash of the device id', async () => {
    const tools = toolsFor({ docs: staff });
    await register(tools);
    const [path, doc] = [...tools.store.entries()].find(([p]) => p.startsWith('staff_devices/'));
    assert.ok(!path.includes(DEVICE));
    assert.ok(!JSON.stringify(doc).includes(DEVICE));
  });
});
