import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { resolveLogin, setUsername } from '../src/student_login.js';
import { linkAccount } from '../src/activation_link.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

// The world's tools plus fake Firebase Auth user admin.
import { setup, issue, attempt } from './_activation_shared.js';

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

test('a new Year 1 student needs a passed interview before the first link', async () => {
  const fresh = () => {
    const { w } = setup();
    w.store.set('students/s1', {
      name: 'Mary Anne Banda', admissionNumber: NUMBER, programType: 'dne',
      status: 'active', year: 1, semester: 1, intake: 'JULY26',
    });
    return w;
  };
  // No interview anywhere: refused, and no code is left behind.
  let w = fresh();
  await failsWith(issueActivation(post({ admissionNumber: NUMBER }), env, w.tools), 409);
  assert.equal(w.store.has(`activation_codes/${KEY}`), false);
  // A pass recorded on the student's record.
  w = fresh();
  w.store.set(`student_interviews/${KEY}`, { result: 'passed', score: 70 });
  assert.equal((await issue(w)).code.length, 8);
  // A pass on the application the student was admitted from.
  w = fresh();
  w.store.set('admission_applications/a1', { admittedNumber: NUMBER, interview: { result: 'passed', score: 70 } });
  assert.equal((await issue(w)).code.length, 8);
  // An application that was not passed does not count.
  w = fresh();
  w.store.set('admission_applications/a1', { admittedNumber: NUMBER, interview: { result: 'not_admitted' } });
  await failsWith(issueActivation(post({ admissionNumber: NUMBER }), env, w.tools), 409);
});

test('students past Year 1 Semester 1 and older records are not asked for an interview', async () => {
  for (const extra of [{ year: 2, semester: 1, intake: 'JULY25' }, { year: 1, semester: 2, intake: 'JULY26' }, { year: 1, semester: 1 }]) {
    const { w } = setup();
    w.store.set('students/s1', { ...w.store.get('students/s1'), ...extra });
    assert.equal((await issue(w)).code.length, 8);
  }
});

test('a student who already has an account can still be reset without an interview', async () => {
  const { w } = setup();
  const { code } = await issue(w);
  await attempt(w, code);
  w.store.set('students/s1', { ...w.store.get('students/s1'), year: 1, semester: 1, intake: 'JULY26' });
  assert.equal((await issue(w, { admissionNumber: NUMBER, reset: true })).code.length, 8);
});

test('a Registrar assistant sends a first link but cannot reset, and a Bursar assistant cannot send', async () => {
  const { w } = setup();
  w.store.set('staff/regasst', { status: 'active', role: 'staffMember', roles: ['registrarAssistant'] });
  w.store.set('staff/bursarasst', { status: 'active', role: 'staffMember', roles: ['bursarAssistant'] });
  w.state.who = 'bursarasst';
  await failsWith(issueActivation(post({ admissionNumber: NUMBER }), env, w.tools), 403);
  w.state.who = 'regasst';
  const { code } = await issue(w);
  await attempt(w, code);
  await failsWith(issueActivation(post({ admissionNumber: NUMBER, reset: true }), env, w.tools), 403);
  await failsWith(blockAccount(post({ admissionNumber: NUMBER }), env, w.tools), 403);
});
