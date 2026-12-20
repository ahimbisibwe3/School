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
  it('lets the Principal issue a code for staff and tutors', async () => {
    for (const uid of ['deputy-1', 'registrar-1', 'bursar-1', 'tutor-1']) {
      const tools = toolsFor(people);
      const { code } = await (await issue(tools, uid)).json();
      assert.match(code, /^[2-9A-HJ-NP-Z]{12}$/);
      assert.equal(tools.store.get(`access_codes/${uid}`).issuedBy, 'principal-1');
    }
  });

  it('lets the Deputy issue for staff and tutors', async () => {
    const tools = toolsFor(people, 'deputy-1');
    await issue(tools, 'registrar-1');
    await issue(tools, 'tutor-1');
  });

  it('never stores the code in the clear and leaves it unconfirmed', async () => {
    const tools = toolsFor(people);
    const { code } = await (await issue(tools, 'registrar-1')).json();
    const stored = tools.store.get('access_codes/registrar-1');
    assert.equal(stored.confirmed, false);
    assert.ok(!JSON.stringify([...tools.store.values()]).includes(code));
  });

  it('replaces the old code at once', async () => {
    const tools = toolsFor(people);
    const first = await (await issue(tools, 'registrar-1')).json();
    const hash = tools.store.get('access_codes/registrar-1').hash;
    const second = await (await issue(tools, 'registrar-1')).json();
    assert.notEqual(first.code, second.code);
    assert.notEqual(tools.store.get('access_codes/registrar-1').hash, hash);
  });

  it('records who issued for whom, and when', async () => {
    const tools = toolsFor(people);
    await issue(tools, 'registrar-1');
    await issue(tools, 'tutor-1');
    const entries = logs(tools);
    assert.equal(entries.length, 2);
    assert.deepEqual(
      entries.map((e) => [e.kind, e.byUid, e.forUid]),
      [['issued', 'principal-1', 'registrar-1'], ['issued', 'principal-1', 'tutor-1']],
    );
    assert.ok(entries.every((e) => e.at instanceof Date));
    assert.ok(!JSON.stringify(entries).match(/[2-9A-HJ-NP-Z]{12}/));
  });

  it('keeps the history of every issue, not just the latest', async () => {
    const tools = toolsFor(people);
    await issue(tools, 'registrar-1');
    await issue(tools, 'registrar-1');
    assert.equal(logs(tools).length, 2);
  });

  it('lets only the Leading Director issue for the Principal', async () => {
    await issue(toolsFor(people, 'leading-1'), 'principal-1');
    await failsWith(issue(toolsFor(people, 'deputy-1'), 'principal-1'), 403);
    await failsWith(issue(toolsFor(people, 'director-2'), 'principal-1'), 403);
  });

  it('lets the Leading Director issue for another Director, and nobody for the Leading Director', async () => {
    await issue(toolsFor(people, 'leading-1'), 'director-2');
    await failsWith(issue(toolsFor(people, 'principal-1'), 'director-2'), 403);
    await failsWith(issue(toolsFor(people, 'principal-1'), 'leading-1'), 403);
    await failsWith(issue(toolsFor(people, 'director-2'), 'leading-1'), 403);
  });

  it('refuses everyone else, tutors and yourself included', async () => {
    await failsWith(issue(toolsFor(people, 'registrar-1'), 'bursar-1'), 403);
    await failsWith(issue(toolsFor(people, 'tutor-1'), 'registrar-1'), 403);
    await failsWith(issue(toolsFor(people, 'principal-1'), 'principal-1'), 403);
    await failsWith(issue(toolsFor(people, 'leading-1'), 'leading-1'), 403);
    await failsWith(issue(toolsFor(people, 'leading-1'), 'tutor-1'), 403);
  });

  it('refuses a suspended or pending caller', async () => {
    const suspended = { ...people, 'staff/principal-1': { status: 'suspended', role: 'principal' } };
    await failsWith(issue(toolsFor(suspended), 'registrar-1'), 403);
  });

  it('only issues for active accounts', async () => {
    const docs = {
      ...people,
      'staff/gone-1': { status: 'terminated', role: 'registrar' },
      'staff/held-1': { status: 'suspended', role: 'bursar' },
    };
    await failsWith(issue(toolsFor(docs), 'gone-1'), 409);
    await failsWith(issue(toolsFor(docs), 'held-1'), 409);
    await failsWith(issue(toolsFor(docs), 'tutor-pending'), 409);
  });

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
