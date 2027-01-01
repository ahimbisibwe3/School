import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { checkKind } from '../src/account_kind.js';
import { keyedHash } from '../src/device_common.js';
import {
  env,
  NUMBER,
  NEXT,
  DEVICE,
  world,
  post,
  fails,
  record,
  reset,
  link,
} from './_account_lock_helpers.js';

describe('device and account type', () => {
  it('locks a device both ways', async () => {
    for (const [first, second] of [['student', 'staff'], ['staff', 'student']]) {
      const w = world();
      await record(w, 'uid-1', first);
      await fails(record(w, 'uid-2', second), 403);
      await fails(checkKind(post({ deviceId: DEVICE, kind: second }), env, w.tools), 403);
      await record(w, 'uid-3', first);
    }
  });

  it('locks an account on any device', async () => {
    const w = world();
    await record(w, 'uid-1', 'student');
    await fails(record(w, 'uid-1', 'staff', 'device-0002'), 403);
  });

  it('treats a remembered staff device as staff', async () => {
    const w = world();
    const deviceKey = await keyedHash(env, 'device', DEVICE);
    w.store.set(`staff_devices/reg_${deviceKey}`, { uid: 'reg', deviceKey });
    await fails(record(w, 'uid-1', 'student'), 403);
  });

  it('lets the Registrar reset student devices only', async () => {
    const w = world();
    await record(w, 'uid-1', 'staff');
    await fails(reset(w, 'reg'), 403);
    await fails(reset(w, 'burs'), 403);
    await reset(w, 'boss');
    await record(w, 'uid-1', 'student');
    await reset(w, 'reg');
    await record(w, 'uid-1', 'staff');
  });

  it('removes a mistaken application on reset', async () => {
    const w = world();
    await record(w, 'uid-1', 'staff');
    w.store.set('staff_applications/uid-1', { status: 'pending' });
    await reset(w, 'boss');
    assert.equal(w.store.has('staff_applications/uid-1'), false);
    assert.equal(w.store.has('account_kinds/uid-1'), false);
  });

  it('keeps a linked student a student after a reset', async () => {
    const w = world();
    await record(w, 'uid-1', 'student');
    link(w);
    await reset(w, 'reg');
    await fails(record(w, 'uid-1', 'staff'), 403);
  });
});
