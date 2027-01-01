import assert from 'node:assert/strict';
import { test } from 'node:test';
import { activate } from '../src/activation_activate.js';
import { blockAccount, issueActivation } from '../src/activation.js';
import { resolveLogin, setUsername } from '../src/student_login.js';
import { linkAccount } from '../src/activation_link.js';
import { KEY, NUMBER, env, failsWith, post, world } from './_student_account_helpers.js';

// The world's tools plus fake Firebase Auth user admin.

export function setup() {
  const w = world();
  const users = new Map();
  w.tools.createUser = async (_e, u) => { users.set(`u-${users.size + 1}`, u); return `u-${users.size}`; };
  w.tools.deleteUser = async (_e, uid) => { users.delete(uid); };
  w.state.who = 'reg';
  return { w, users };
}

export const issue = async (w, body = { admissionNumber: NUMBER }) =>
  (await issueActivation(post(body), env, w.tools)).json();

export const attempt = (w, code, over = {}) => activate(post({
  admissionNumber: NUMBER, fullNames: 'banda MARY anne', code, password: 'longenough1', ...over,
}), env, w.tools);
