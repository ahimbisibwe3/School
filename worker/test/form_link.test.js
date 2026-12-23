import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { redeemForm } from '../src/form_link.js';
import { formPage } from '../src/form_page.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

function setup() {
  const w = world();
  const users = new Map();
  w.tools.createUser = async (_e, u) => { users.set(`u-${users.size + 1}`, u); return `u-${users.size}`; };
  w.tools.deleteUser = async (_e, uid) => { users.delete(uid); };
  w.state.who = 'reg';
  w.store.set(`student_contacts/${KEY}`, { phone: '0771234567', email: 'mary@mail.com' });
  return w;
}

const issue = async (w) =>
  (await issueActivation(post({ admissionNumber: NUMBER }), env, w.tools)).json();
const redeem = (w, link) =>
  redeemForm(post({ token: link.split('#')[1] }), env, w.tools);

test('issuing returns a link and the phone; the token is not stored anywhere', async () => {
  const w = setup();
  const out = await issue(w);
  assert.match(out.link, /^https:\/\/[^/]+\/f#[A-Za-z0-9_-]{30,}$/);
  assert.equal(out.phone, '0771234567');
  const secret = out.link.split('#')[1];
  const everything = JSON.stringify([...w.store.entries()]);
  assert.equal(everything.includes(secret), false, 'token not stored');
  assert.equal(everything.includes(out.code), false, 'code not stored in the clear');
});

test('the link shows the form once: name, number, code, contacts', async () => {
  const w = setup();
  const out = await issue(w);
  const d = await (await redeem(w, out.link)).json();
  assert.equal(d.code, out.code);
  assert.equal(d.admissionNumber, NUMBER);
  assert.equal(d.name, 'Mary Anne Banda');
  assert.equal(d.email, 'mary@mail.com');
  assert.equal(d.phone, '0771234567');
  assert.equal(d.expiresAt, out.expiresAt);
  await failsWith(redeem(w, out.link), 410); // second open
});

test('two opens at once: only one gets the details', async () => {
  const w = setup();
  const out = await issue(w);
  const results = await Promise.allSettled([redeem(w, out.link), redeem(w, out.link)]);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
});

test('an expired, made-up or empty token is refused the same way', async () => {
  const w = setup();
  const out = await issue(w);
  const link = [...w.store.keys()].find((k) => k.startsWith('admission_form_links/'));
  w.store.get(link).expiresAt = new Date(Date.now() - 1000);
  await failsWith(redeem(w, out.link), 410);
  await failsWith(redeemForm(post({ token: 'x'.repeat(32) }), env, w.tools), 410);
  await failsWith(redeemForm(post({}), env, w.tools), 410);
});

test('a new code replaces the old link; activation and block leave none behind', async () => {
  const w = setup();
  const first = await issue(w);
  const second = await issue(w);
  await failsWith(redeem(w, first.link), 410);
  assert.ok((await redeem(w, second.link)).ok);

  const third = await issue(w);
  await activate(post({
    admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', code: third.code, password: 'longenough1',
  }), env, w.tools);
  await failsWith(redeem(w, third.link), 410);

  const again = await (await issueActivation(post({ admissionNumber: NUMBER, reset: true }), env, w.tools)).json();
  await failsWith(redeem(w, third.link), 410);
  await activate(post({
    admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', code: again.code, password: 'longenough1',
  }), env, w.tools);
  // A block leaves no link behind either.
  await blockAccount(post({ admissionNumber: NUMBER }), env, w.tools);
  const left = [...w.store.keys()].filter(
    (k) => k.startsWith('admission_form_links/') || k.startsWith('admission_form_latest/'));
  assert.deepEqual(left, []);
});

test('the page is served with a strict policy and only https store links', async () => {
  const res = formPage({
    PLAY_STORE_URL: 'https://play.google.com/store/apps/details?id=com.schools.app',
    PALM_STORE_URL: 'javascript:alert(1)', APK_URL: 'https://example.com/a"><script>',
  });
  const html = await res.text();
  assert.match(res.headers.get('Content-Security-Policy'), /default-src 'none'/);
  assert.equal(res.headers.get('Cache-Control'), 'no-store');
  assert.ok(html.includes('play.google.com'));
  assert.equal(html.includes('javascript:alert'), false);
  assert.equal(html.includes('"><script>'), false);
});
