import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { redeemForm } from '../src/form_link.js';
import { formPage } from '../src/form_page.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

export function setup() {
  const w = world();
  const users = new Map();
  w.tools.createUser = async (_e, u) => { users.set(`u-${users.size + 1}`, u); return `u-${users.size}`; };
  w.tools.deleteUser = async (_e, uid) => { users.delete(uid); };
  w.state.who = 'reg';
  w.store.set(`student_contacts/${KEY}`, { phone: '0771234567', email: 'mary@mail.com' });
  return w;
}

export const issue = async (w) =>
  (await issueActivation(post({ admissionNumber: NUMBER }), env, w.tools)).json();

export const redeem = (w, link) =>
  redeemForm(post({ token: link.split('#')[1] }), env, w.tools);
