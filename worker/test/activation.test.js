import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { resolveLogin, setUsername } from '../src/student_login.js';
import { linkAccount } from '../src/activation_link.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

// The world's tools plus fake Firebase Auth user admin.
function setup() {
  const w = world();
  const users = new Map();
  w.tools.createUser = async (_e, u) => { users.set(`u-${users.size + 1}`, u); return `u-${users.size}`; };
  w.tools.deleteUser = async (_e, uid) => { users.delete(uid); };
  w.state.who = 'reg';
  return { w, users };
}

const issue = async (w, body = { admissionNumber: NUMBER }) =>
  (await issueActivation(post(body), env, w.tools)).json();

const attempt = (w, code, over = {}) => activate(post({
  admissionNumber: NUMBER, fullNames: 'banda MARY anne', code, password: 'longenough1', ...over,
}), env, w.tools);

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
  const resolve = async (identifier) =>
    (await resolveLogin(post({ identifier }), env, w.tools)).json();
  assert.equal((await resolve(NUMBER.toLowerCase())).email, email);
  assert.equal((await resolve('mary.banda')).email, email);
  assert.equal((await resolve('real@mail.com')).email, 'real@mail.com');
  const unknown = (await resolve('nobody.here')).email;
  assert.match(unknown, /@students\.school\.invalid$/);
  assert.equal((await resolve('nobody.here')).email, unknown, 'stable, so it cannot be told apart by repeating');
});

test('usernames are unique, shaped, and change once every 30 days', async () => {
  const { w } = setup();
  await attempt(w, (await issue(w)).code);
  w.state.who = 'u-1';
  const set = (username) => setUsername(post({ username }), env, w.tools);
  await failsWith(set('ab'), 400);
  await failsWith(set('has space'), 400);
  await set('mary.banda');
  await failsWith(set('mary.b2'), 429);
  w.store.get('student_links/u-1').usernameChangedAt = new Date(Date.now() - 31 * 864e5);
  w.store.set('student_usernames/taken.one', { admissionKey: 'other', uid: 'x' });
  await failsWith(set('taken.one'), 409);
  await set('mary.b2');
  assert.equal(w.store.has('student_usernames/mary.banda'), false, 'old name freed');
});

test('a signed-in Google or email account links with the same checks and burns the code', async () => {
  const { w, users } = setup();
  const { code } = await issue(w);
  w.state.who = 'google-uid';
  const link = (over = {}) => linkAccount(post({
    admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', code, ...over,
  }), env, w.tools);
  await failsWith(link({ fullNames: 'Someone Else' }), 403);
  assert.equal((await (await link()).json()).linked, true);
  assert.equal(users.size, 0, 'no new sign-in is created');
  assert.equal(w.store.get(`student_link_owners/${KEY}`).uid, 'google-uid');
  assert.equal(w.store.get('student_links/google-uid').admissionKey, KEY);
  await failsWith(link(), 409); // already linked
  w.state.who = 'another';
  await failsWith(link(), 403); // code used
});
