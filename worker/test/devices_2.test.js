import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { createOrChangeCode, registerDevice } from '../src/devices.js';
import {
  env,
  now,
  toolsFor,
  staff,
  closed,
  post,
  register,
  failsWith,
} from './_devices_helpers.js';

describe('POST /device/register', () => {
  it('needs a signed-in, active account', async () => {
    await failsWith(register(toolsFor()), 403);
    await failsWith(register(toolsFor({ docs: { 'staff/uid-1': { status: 'suspended' } } })), 403);
    const noToken = new Request('https://worker.example/x', { method: 'POST', body: '{}' });
    await failsWith(registerDevice(noToken, env, toolsFor({ docs: staff })), 401);
  });

  it('remembers the device with no code while registration is open', async () => {
    const tools = toolsFor({ docs: staff });
    const body = await (await register(tools)).json();
    assert.equal(body.registered, true);
    assert.equal(body.newCode, undefined);
    assert.equal([...tools.store.keys()].filter((p) => p.startsWith('staff_devices/')).length, 1);
  });

  it('works for tutors too', async () => {
    const tools = toolsFor({ docs: { 'tutors/uid-1': { status: 'active' } } });
    assert.equal((await (await register(tools)).json()).registered, true);
  });

  it('refuses a pending tutor', async () => {
    const tools = toolsFor({ docs: { 'tutors/uid-1': { status: 'pending' } } });
    await failsWith(register(tools), 403);
  });

  it('needs the code when closed, then kills it and issues a new one', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    // First code, issued while signed in on a recognised device.
    const first = (await (await createOrChangeCode(post({}), env, tools)).json()).code;

    const res = await register(tools, { code: first.toLowerCase() });
    const body = await res.json();
    assert.equal(body.registered, true);
    assert.match(body.newCode, /^[2-9A-HJ-NP-Z]{12}$/);
    assert.notEqual(body.newCode, first);

    // The used code is dead: a second device cannot use it.
    await failsWith(
      registerDevice(post({ deviceId: 'second-device-0002', platform: 'android', code: first }),
        env, tools), 403);
    // The new one works.
    const again = await registerDevice(
      post({ deviceId: 'second-device-0002', platform: 'android', code: body.newCode }),
      env, tools);
    assert.equal((await again.json()).registered, true);
  });

  it('refuses a wrong or missing code when closed', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    await createOrChangeCode(post({}), env, tools);
    await failsWith(register(tools, { code: 'AAAAAAAAAAAA' }), 403);
    await failsWith(register(tools), 403);
    assert.equal([...tools.store.keys()].some((p) => p.startsWith('staff_devices/')), false);
  });

  it('refuses when closed and the person has no code at all', async () => {
    await failsWith(register(toolsFor({ docs: { ...staff, ...closed } }), { code: 'AAAAAAAAAAAA' }), 403);
  });

  it('does not ask a known device for a code again', async () => {
    const tools = toolsFor({ docs: staff });
    await register(tools);
    tools.store.set('system/registration', { open: false });
    const body = await (await register(tools)).json();
    assert.equal(body.registered, true);
    assert.equal(body.newCode, undefined);
  });

  it('locks for 15 minutes after 5 wrong codes, even for the right code', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    const code = (await (await createOrChangeCode(post({}), env, tools)).json()).code;
    for (let i = 0; i < 5; i++) await failsWith(register(tools, { code: 'AAAAAAAAAAAA' }), 403);
    await failsWith(register(tools, { code }), 429);
    // Another device of the same account is locked too (per account).
    await failsWith(
      registerDevice(post({ deviceId: 'second-device-0002', platform: 'android', code }), env, tools),
      429);
  });

  it('locks the device for every account', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    for (let i = 0; i < 5; i++) await failsWith(register(tools, { code: 'AAAAAAAAAAAA' }), 403);
    tools.verifyIdTokenClaims = async () => ({ sub: 'uid-2', auth_time: now() });
    tools.store.set('staff/uid-2', { status: 'active', role: 'bursar' });
    await failsWith(register(tools, { code: 'BBBBBBBBBBBB' }), 429);
  });

  it('allows a try again once the lock has passed', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    const code = (await (await createOrChangeCode(post({}), env, tools)).json()).code;
    for (let i = 0; i < 5; i++) await failsWith(register(tools, { code: 'AAAAAAAAAAAA' }), 403);
    for (const [path, doc] of tools.store) {
      if (path.startsWith('access_attempts/')) {
        tools.store.set(path, { ...doc, lockedUntil: new Date(Date.now() - 1000).toISOString() });
      }
    }
    assert.equal((await (await register(tools, { code })).json()).registered, true);
  });

  it('a right code clears earlier wrong attempts', async () => {
    const tools = toolsFor({ docs: { ...staff, ...closed } });
    const code = (await (await createOrChangeCode(post({}), env, tools)).json()).code;
    await failsWith(register(tools, { code: 'AAAAAAAAAAAA' }), 403);
    await register(tools, { code });
    assert.equal([...tools.store.keys()].some((p) => p.startsWith('access_attempts/')), false);
  });

  it('refuses a bad platform', async () => {
    await failsWith(register(toolsFor({ docs: staff }), { platform: 'toaster' }), 400);
  });
});
