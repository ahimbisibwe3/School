import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { fees, kampalaDay } from '../src/fees.js';

describe('fee lookup', () => {
  it('needs a signed-in student or guardian: the payment-code and parent-question paths are gone', async () => {
    const body = JSON.stringify({ code: 'PN12345', guardian: 'John Okot', answers: {} });
    await assert.rejects(
      fees(new Request('https://worker.example/fees', { method: 'POST', body }), {}),
      (e) => e.status === 401,
    );
  });
});

describe('Kampala day', () => {
  it('rolls over at midnight GMT+3, three hours before UTC', () => {
    assert.equal(kampalaDay(Date.parse('2026-12-10T20:59:59Z')), '2026-12-10');
    assert.equal(kampalaDay(Date.parse('2026-12-10T21:00:00Z')), '2026-12-11');
    assert.equal(kampalaDay(Date.parse('2026-12-31T21:30:00Z')), '2027-01-01');
  });
});
