import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { resolveLogin, setUsername } from '../src/student_login.js';
import { linkAccount } from '../src/activation_link.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

// The world's tools plus fake Firebase Auth user admin.
import { setup, issue, attempt } from './_activation_shared.js';

test('Registrar issues a code; names in any order and the code with a dash activate', async () => {
  const { w, users } = setup();
  const { code } = await issue(w);
  assert.equal(code.length, 8);
  assert.notEqual(JSON.stringify([...w.store.values()]).includes(code), true, 'never stored in the clear');
  const res = await (await attempt(w, `${code.slice(0, 4)}-${code.slice(4).toLowerCase()}`)).json();
  assert.equal(res.activated, true);
  assert.equal(users.size, 1);
  assert.equal(w.store.get(`student_link_owners/${KEY}`).uid, 'u-1');
  assert.equal(w.store.get('student_links/u-1').loginEmail, res.email);
});

test('a code works once', async () => {
  const { w } = setup();
  const { code } = await issue(w);
  await attempt(w, code);
  await failsWith(attempt(w, code), 403);
});

test('an expired code, a wrong code and wrong names are all the same refusal', async () => {
  const { w } = setup();
  const { code } = await issue(w);
  await failsWith(attempt(w, 'ZZZZZZZZ'), 403);
  await failsWith(attempt(w, code, { fullNames: 'Someone Else' }), 403);
  w.store.get(`activation_codes/${KEY}`).expiresAt = new Date(Date.now() - 1000);
  await failsWith(attempt(w, code), 403);
});

test('a short password is refused and the code stays usable', async () => {
  const { w } = setup();
  const { code } = await issue(w);
  await failsWith(attempt(w, code, { password: 'short' }), 400);
  assert.equal((await (await attempt(w, code)).json()).activated, true);
});

test('guesses are limited per admission number', async () => {
  const { w } = setup();
  await issue(w);
  for (let i = 0; i < 10; i++) await failsWith(attempt(w, 'AAAAAAAA'), 403);
  await failsWith(attempt(w, 'AAAAAAAA'), 429);
});

test('only Registrar level issues codes; an existing account needs reset', async () => {
  const { w } = setup();
  w.state.who = 'tutorish';
  await failsWith(issueActivation(post({ admissionNumber: NUMBER }), env, w.tools), 403);
  w.state.who = 'reg';
  const { code } = await issue(w);
  await attempt(w, code);
  await failsWith(issueActivation(post({ admissionNumber: NUMBER }), env, w.tools), 409);
});

test('reset cuts the old account off and a new code activates again', async () => {
  const { w, users } = setup();
  await attempt(w, (await issue(w)).code);
  const again = await issue(w, { admissionNumber: NUMBER, reset: true });
  assert.equal(users.size, 0, 'old sign-in deleted');
  assert.equal(w.store.has(`student_link_owners/${KEY}`), false);
  assert.equal((await (await attempt(w, again.code)).json()).activated, true);
});

test('block cuts the account off and issues no code', async () => {
  const { w, users } = setup();
  await attempt(w, (await issue(w)).code);
  await blockAccount(post({ admissionNumber: NUMBER }), env, w.tools);
  assert.equal(users.size, 0);
  assert.equal(w.store.has(`activation_codes/${KEY}`), false);
});

test('login resolves an admission number and a username, never revealing unknown names', async () => {
  const { w } = setup();
  const { email } = await (await attempt(w, (await issue(w)).code)).json();
  w.state.who = 'u-1';
  await setUsername(post({ username: 'Mary.Banda' }), env, w.tools);
  w.tools.verifyPassword = async (_e, to, p) => to === email && p === 'longenough1';
  const resolve = async (identifier, password = 'longenough1') =>
    (await resolveLogin(post({ identifier, password }), env, w.tools)).json();
  assert.equal((await resolve(NUMBER.toLowerCase())).email, email);
  assert.equal((await resolve('mary.banda')).email, email);
  assert.equal((await resolve('real@mail.com')).email, 'real@mail.com');
  const unknown = (await resolve('nobody.here')).email;
  assert.match(unknown, /@students\.school\.invalid$/);
  assert.equal((await resolve('nobody.here')).email, unknown, 'stable, so it cannot be told apart by repeating');
  // Without the right password a real account answers like an unknown name.
  for (const password of ['', 'wrong-password']) {
    for (const identifier of [NUMBER, 'mary.banda']) {
      const got = (await resolve(identifier, password)).email;
      assert.notEqual(got, email);
      assert.match(got, /^[0-9a-f]{20}@students\.school\.invalid$/);
    }
  }
});
