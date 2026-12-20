import { describe, it, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import {
  bearer, mine, published, reset, startWorker, issuedBuilt, ISSUED, studentAuth,
} from './_circular_worker_helpers.js';

let mf;
before(() => { mf = startWorker(); });
after(() => mf.dispose());

const ask = async (body, method = 'POST', headers = studentAuth()) => {
  const res = await fetch(new URL('/circular', await mf.ready), {
    method, headers, body: method === 'POST' ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, body: await res.json() };
};

describe('student circular: who may ask', () => {
  beforeEach(() => reset({ [ISSUED]: issuedBuilt() }, [['2027-01', published()]]));

  it('needs a sign-in: no token, a forged token and an account with no link are all refused', async () => {
    assert.equal((await ask(mine(), 'POST', {})).status, 401);
    assert.equal((await ask(mine(), 'POST', { Authorization: 'Bearer junk' })).status, 401);
    assert.equal((await ask(mine(), 'POST', { Authorization: `Bearer ${bearer('nobody')}` })).status, 403);
  });

  it('needs no payment code and ignores a typed one', async () => {
    assert.equal((await ask(mine())).status, 200);
    assert.equal((await ask({ code: 'NOPE99' })).status, 200);
  });

  it('allows only POST', async () => {
    assert.equal((await ask(null, 'GET')).status, 405);
  });

  it('shares the daily lookup quota with the fee check', async () => {
    for (let i = 0; i < 5; i++) assert.equal((await ask(mine())).status, 200);
    assert.equal((await ask(mine())).status, 429);
  });
});
