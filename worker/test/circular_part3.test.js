import { describe, it, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import {
  block, mine, studentAuth, published, reset, startWorker, issuedBuilt, ISSUED,
} from './_circular_worker_helpers.js';

let mf;

before(() => { mf = startWorker(); });

after(() => mf.dispose());

const ask = async (body, method = 'POST') => {
  const res = await fetch(new URL('/circular', await mf.ready), {
    method, headers: studentAuth(), body: method === 'POST' ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, body: await res.json() };
};

const start = (docs = {}) => reset({ [ISSUED]: issuedBuilt(), ...docs }, [['2027-01', published()]]);

describe('student circular: details and parts the Bursar chose', () => {
  it('shows only the chosen detail rows and leaves out the hidden parts', async () => {
    const issued = issuedBuilt();
    issued.snapshot = {
      ...issued.snapshot,
      bio: [{ label: 'Name', value: 'Mary Achieng' }, { label: 'District', value: 'Gulu' }, { label: 'Empty', value: '' }],
      hidden: ['reporting', 'before', 'requirements'],
      secret: 'never shown',
    };
    reset({ [ISSUED]: issued }, [['2027-01', published()]]);
    const { body } = await ask(mine());
    assert.deepEqual(body.circular.bio, [
      { label: 'Name', value: 'Mary Achieng' }, { label: 'District', value: 'Gulu' },
    ]);
    assert.equal(body.dates, null);
    assert.equal(body.balance, null);
    assert.deepEqual(body.class.requirements, []);
    assert.equal(JSON.stringify(body).includes('never shown'), false);
  });

  it('takes out the fees, plan and payment sections when asked, and says which are removed', async () => {
    const issued = issuedBuilt();
    issued.snapshot = { ...issued.snapshot, hidden: ['fees', 'plan', 'payment', 'reporting', 'nonsense'] };
    reset({ [ISSUED]: issued }, [['2027-01', published()]]);
    const { body } = await ask(mine());
    assert.deepEqual(body.class.lines, []);
    assert.equal(body.class.total, 0);
    assert.equal(body.class.plan.startMinimum, 0);
    assert.equal(body.circular.payment.accountNumber, '');
    assert.deepEqual(body.removed, ['fees', 'plan', 'payment', 'reporting']);
  });

  it('removes nothing when nothing was hidden', async () => {
    reset({ [ISSUED]: issuedBuilt() }, [['2027-01', published()]]);
    const { body } = await ask(mine());
    assert.deepEqual(body.removed, []);
    assert.ok(body.class.lines.length > 0);
  });

  it('shows no detail rows when none were chosen', async () => {
    reset({ [ISSUED]: issuedBuilt() }, [['2027-01', published()]]);
    assert.deepEqual((await ask(mine())).body.circular.bio, []);
  });
});
