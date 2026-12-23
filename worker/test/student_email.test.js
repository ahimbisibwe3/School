import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { issueActivation } from '../src/activation.js';
import { addEmail, ownEmails, removeEmail, syncRegistrarEmail } from '../src/student_email.js';
import { resolveLogin } from '../src/student_login.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

function setup({ contactEmail = 'mary@mail.com', refuse = [] } = {}) {
  const w = world();
  const users = new Map();
  w.tools.createUser = async (_e, u) => {
    if (refuse.includes(u.email)) throw new Error('exists');
    users.set(`u-${users.size + 1}`, u);
    return `u-${users.size}`;
  };
  w.tools.deleteUser = async (_e, uid) => { users.delete(uid); };
  w.tools.setEmail = async (_e, uid, email) => { users.get(uid).email = email; };
  if (contactEmail) w.store.set(`student_contacts/${KEY}`, { email: contactEmail, phone: '0771234567' });
  w.state.who = 'reg';
  return { w, users };
}

const activateIt = async (w) => {
  const { code } = await (await issueActivation(post({ admissionNumber: NUMBER }), env, w.tools)).json();
  return (await activate(post({
    admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', code, password: 'longenough1',
  }), env, w.tools)).json();
};

test('the email the Registrar holds becomes the sign-in email', async () => {
  const { w, users } = setup();
  const res = await activateIt(w);
  assert.equal(res.email, 'mary@mail.com');
  assert.equal(users.get('u-1').email, 'mary@mail.com');
  assert.equal(w.store.get('student_links/u-1').registrarEmail, 'mary@mail.com');
});

test('no email on record, or one another account already uses, falls back to the hidden address', async () => {
  for (const opts of [{ contactEmail: '' }, { refuse: ['mary@mail.com'] }]) {
    const { w } = setup(opts);
    const res = await activateIt(w);
    assert.match(res.email, /@students\.school\.invalid$/);
    assert.equal(w.store.get('student_links/u-1').registrarEmail, undefined);
  }
});

test('a student sees the Registrar email and can add one more, which signs in to the same account', async () => {
  const { w } = setup();
  await activateIt(w);
  w.state.who = 'u-1';
  const own = await (await ownEmails(post({}), env, w.tools)).json();
  assert.equal(own.registrarEmail, 'mary@mail.com');
  assert.equal(own.phone, '0771234567');
  assert.equal(own.username, '');
  await addEmail(post({ email: 'Mary.Other@Mail.com' }), env, w.tools);
  const resolve = async (identifier) => (await resolveLogin(post({ identifier }), env, w.tools)).json();
  assert.equal((await resolve('mary.other@mail.com')).email, 'mary@mail.com');
  assert.equal((await resolve('someone@else.com')).email, 'someone@else.com');
  // A second add replaces the first; the Registrar's stays.
  await addEmail(post({ email: 'third@mail.com' }), env, w.tools);
  assert.equal((await resolve('mary.other@mail.com')).email, 'mary.other@mail.com');
  assert.equal((await resolve('third@mail.com')).email, 'mary@mail.com');
  assert.equal(w.store.get('student_links/u-1').registrarEmail, 'mary@mail.com');
  await removeEmail(post({}), env, w.tools);
  assert.equal((await resolve('third@mail.com')).email, 'third@mail.com');
});

test('an extra email cannot be the Registrar email, another student\u2019s record email, or already taken', async () => {
  const { w } = setup();
  await activateIt(w);
  w.state.who = 'u-1';
  const add = (email) => addEmail(post({ email }), env, w.tools);
  await failsWith(add('mary@mail.com'), 400);
  await failsWith(add('not an email'), 400);
  await failsWith(add('x@students.school.invalid'), 400);
  w.store.set('student_contacts/OTHER_STUDENT', { email: 'classmate@mail.com' });
  const base = w.tools.query;
  w.tools.query = async (e, p, q) => {
    if (q.from?.[0]?.collectionId === 'student_contacts') {
      const v = q.where?.fieldFilter?.value?.stringValue;
      return v === 'classmate@mail.com' ? [{ id: 'OTHER_STUDENT', email: v }] : [];
    }
    return base(e, p, q);
  };
  await failsWith(add('classmate@mail.com'), 409);
  await add('free@mail.com');
  w.state.who = 'u-2';
  w.store.set('student_links/u-2', { admissionKey: 'OTHER', studentId: 's2', loginEmail: 'o@x.com' });
  await failsWith(add('free@mail.com'), 409);
});

test('only the Registrar level syncs a corrected email, and the account follows it', async () => {
  const { w, users } = setup();
  await activateIt(w);
  w.store.set(`student_contacts/${KEY}`, { email: 'mary.new@mail.com' });
  w.state.who = 'tutorish';
  await failsWith(syncRegistrarEmail(post({ admissionNumber: NUMBER }), env, w.tools), 403);
  w.state.who = 'reg';
  const out = await (await syncRegistrarEmail(post({ admissionNumber: NUMBER }), env, w.tools)).json();
  assert.deepEqual(out, { email: 'mary.new@mail.com', changed: true });
  assert.equal(users.get('u-1').email, 'mary.new@mail.com');
  assert.equal(w.store.get('student_links/u-1').loginEmail, 'mary.new@mail.com');
  const again = await (await syncRegistrarEmail(post({ admissionNumber: NUMBER }), env, w.tools)).json();
  assert.equal(again.changed, false);
});

test('sync refuses a student with no account or no email on record', async () => {
  const { w } = setup();
  await failsWith(syncRegistrarEmail(post({ admissionNumber: NUMBER }), env, w.tools), 404);
  await activateIt(w);
  w.store.set(`student_contacts/${KEY}`, { phone: '0771234567' });
  await failsWith(syncRegistrarEmail(post({ admissionNumber: NUMBER }), env, w.tools), 400);
});
