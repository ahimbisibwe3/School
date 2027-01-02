import assert from 'node:assert/strict';
import { test } from 'node:test';
import { countGuess } from '../src/student_account.js';

const counting = () => {
  const counts = new Map();
  return {
    increment: async (_e, path, _f, by) => {
      counts.set(path, (counts.get(path) ?? 0) + by);
      return counts.get(path);
    },
  };
};
const from = (ip) => new Request('https://w.test/x', { headers: { 'CF-Connecting-IP': ip } });
const guess = (tools, ip) => countGuess({}, tools, from(ip), 'act_KEY');

test('one caller cannot lock everyone else out', async () => {
  const tools = counting();
  for (let i = 0; i < 10; i++) await guess(tools, '10.0.0.1');
  for (let i = 0; i < 100; i++) await assert.rejects(guess(tools, '10.0.0.1'), { status: 429 });
  await guess(tools, '10.0.0.2');
});

test('many callers together are still limited', async () => {
  const tools = counting();
  for (let i = 0; i < 50; i++) await guess(tools, `10.0.1.${i}`);
  await assert.rejects(guess(tools, '10.0.2.1'), { status: 429 });
});
