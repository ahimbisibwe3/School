import assert from 'node:assert/strict';
import { test } from 'node:test';
import { studentRoute } from '../src/routes_students.js';

const call = (method, path) =>
  studentRoute(new Request(`https://worker.example${path}`, { method, body: method === 'POST' ? '{}' : undefined }), {}, path);

test('the PIN, the self-claim by date of birth and every approve-to-link route are gone', () => {
  for (const path of [
    '/student/claim', '/student/claim/accept', '/student/claim/request', '/student/claim/requests',
    '/student/claim/requests/decide', '/student/claims', '/student/claims/decide',
    '/student/pin', '/student/pin/verify', '/student/pin/reset',
  ]) {
    for (const method of ['GET', 'POST']) assert.equal(call(method, path), undefined, `${method} ${path}`);
  }
});

test('the activation-code routes are the way in', () => {
  for (const path of [
    '/student/activate', '/student/link', '/student/guardian/session', '/student/login/resolve',
    '/student/username', '/student/activation/issue', '/student/activation/block',
  ]) {
    const result = call('POST', path);
    assert.ok(result instanceof Promise, path);
    result.catch(() => {}); // no body or env here: only that the route exists
  }
});
