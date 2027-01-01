import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { issueCodeForOther } from '../src/recovery.js';
import { createOrChangeCode, registerDevice } from '../src/devices.js';
import {
  env,
  toolsFor,
  people,
  post,
  issue,
  failsWith,
  logs,
} from './_recovery_helpers.js';

describe('POST /access-code/issue', () => {
  it('refuses unknown people and bad input', async () => {
    await failsWith(issue(toolsFor(people), 'nobody-1'), 404);
    await failsWith(issue(toolsFor(people), 'a/b'), 400);
    await failsWith(issue(toolsFor(people), 'x'), 400);
    await failsWith(issueCodeForOther(post('/x', {}), env, toolsFor(people)), 400);
    await failsWith(issueCodeForOther(post('/x', { uid: 5 }), env, toolsFor(people)), 400);
  });
  it('needs a token', async () => {
    const bare = new Request('https://worker.example/x', { method: 'POST', body: '{}' });
    await failsWith(issueCodeForOther(bare, env, toolsFor(people)), 401);
  });
  it('gives a code the person can use on a new phone while registration is closed', async () => {
    const docs = { ...people, 'system/registration': { open: false } };
    const issuer = toolsFor(docs);
    const { code } = await (await issue(issuer, 'registrar-1')).json();
    // The person, on a new phone, using the handed-over code.
    const person = toolsFor(docs, 'registrar-1');
    for (const [k, v] of issuer.store) person.store.set(k, v);
    const res = await registerDevice(
      post('/device/register', { deviceId: 'new-phone-device-1', platform: 'android', code }),
      env, person);
    const body = await res.json();
    assert.equal(body.registered, true);
    assert.notEqual(body.newCode, code); // the used code died; a new one is shown
  });
  it('lets the person replace a handed-over code they never confirmed, with no password check', async () => {
    const issuer = toolsFor(people);
    const { code } = await (await issue(issuer, 'registrar-1')).json();
    const person = toolsFor(people, 'registrar-1');
    for (const [k, v] of issuer.store) person.store.set(k, v);
    const own = new Request('https://worker.example/x', {
      method: 'POST',
      headers: { Authorization: 'Bearer token' },
    });
    const next = await (await createOrChangeCode(own, env, person)).json();
    assert.notEqual(next.code, code);
  });
});
