import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { runAccessCleanup } from '../src/recovery.js';
import {
  env,
  toolsFor,
  people,
} from './_recovery_helpers.js';

describe('daily cleanup', () => {
  it('clears suspended and terminated accounts and nobody else', async () => {
    const tools = toolsFor({
      ...people,
      'staff/gone-1': { status: 'terminated', role: 'registrar' },
      'staff/held-1': { role: 'staffMember', roles: ['tutor'], status: 'suspended' },
      'access_codes/gone-1': { hash: 'h' },
      'access_codes/held-1': { hash: 'h' },
      'access_codes/tutor-1': { hash: 'h' },
      'access_attempts/uid_gone-1': { failures: 1 },
      'staff_devices/gone-1_a': { uid: 'gone-1' },
      'staff_devices/held-1_a': { uid: 'held-1' },
      'staff_devices/tutor-1_a': { uid: 'tutor-1' },
      'staff_devices/registrar-1_a': { uid: 'registrar-1' },
    });
    const result = await runAccessCleanup(env, tools);
    assert.equal(result.devices, 2);
    for (const p of ['access_codes/gone-1', 'access_codes/held-1', 'access_attempts/uid_gone-1',
      'staff_devices/gone-1_a', 'staff_devices/held-1_a']) {
      assert.equal(tools.store.has(p), false, p);
    }
    for (const p of ['access_codes/tutor-1', 'staff_devices/tutor-1_a', 'staff_devices/registrar-1_a']) {
      assert.ok(tools.store.has(p), p);
    }
  });

  it('does nothing, cheaply, when everyone is active', async () => {
    const tools = toolsFor({ ...people, 'staff_devices/tutor-1_a': { uid: 'tutor-1' } });
    let calls = 0;
    const counted = { ...tools, query: async (...a) => { calls++; return tools.query(...a); } };
    assert.deepEqual(await runAccessCleanup(env, counted), { accounts: 0, devices: 0 });
    assert.equal(calls, 1);
    assert.ok(tools.store.has('staff_devices/tutor-1_a'));
  });
});
