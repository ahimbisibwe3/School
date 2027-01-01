import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { issueActivation } from '../src/activation.js';
import { addEmail, ownEmails, removeEmail, syncRegistrarEmail } from '../src/student_email.js';
import { resolveLogin } from '../src/student_login.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

export function setup({ contactEmail = 'mary@mail.com', refuse = [] } = {}) {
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

export const activateIt = async (w) => {
  const { code } = await (await issueActivation(post({ admissionNumber: NUMBER }), env, w.tools)).json();
  return (await activate(post({
    admissionNumber: NUMBER, fullNames: 'Mary Anne Banda', code, password: 'longenough1',
  }), env, w.tools)).json();
};
