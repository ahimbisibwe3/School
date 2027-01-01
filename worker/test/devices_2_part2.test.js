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
