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

describe('student circular: his own issued copy', () => {
  beforeEach(() => start());

  it('gives the student the circular that was given to him', async () => {
    const { status, body } = await ask(mine());
    assert.equal(status, 200);
    assert.equal(body.circular.title, 'January 2027');
    assert.equal(body.circular.payment.noCash, true);
    assert.equal(body.class.classKey, 'certificateNursing_Y1S2');
    assert.equal(body.class.total, 2000000);
    assert.deepEqual(body.dates, { reportingDate: '2027-01-24', reportingTime: '17:00', note: 'Bring your ID' });
    assert.equal(body.student.name, 'Mary Achieng');
    assert.equal(body.issued.kind, 'built');
    assert.deepEqual(body.issued.corrections, []);
  });

  it('carries the Registrar\u2019s name and position when the dates were signed', async () => {
    const issued = issuedBuilt();
    issued.snapshot.dates = { ...issued.snapshot.dates, signedName: 'Rose Namatovu', signedPosition: 'Registrar' };
    start({ [ISSUED]: issued });
    const { body } = await ask(mine());
    assert.equal(body.dates.signedName, 'Rose Namatovu');
    assert.equal(body.dates.signedPosition, 'Registrar');
  });

  it('shows his own balance from before, never another student\'s', async () => {
    const { body } = await ask(mine());
    assert.deepEqual(body.balance, {
      tuitionClear: false, tuitionBehind: 150000, requirementsClear: false,
      requirementsBehind: [{ name: 'Brooms', quantity: 2 }],
    });
    start({ 'circular_issued/2027-01_PN99999': issuedBuilt({ paymentNumber: 'PN99999' }) });
    assert.equal(JSON.stringify((await ask(mine())).body).includes('PN99999'), false);
  });

  it('shows the frozen copy, not what the class block says now', async () => {
    start({ 'circulars/2027-01/classes/certificateNursing_Y1S2': block('Changed', 9) });
    const { body } = await ask(mine());
    assert.equal(body.class.total, 2000000);
    assert.equal(body.class.label, 'Next class');
  });

  it('has nothing for a student who was not given his circular yet', async () => {
    reset({}, [['2027-01', published()]]);
    const { status, body } = await ask(mine());
    assert.equal(status, 404);
    assert.match(JSON.stringify(body), /not been given to you yet/i);
  });

  it('shows when and why it was corrected, never what it said before', async () => {
    start({ [ISSUED]: issuedBuilt({ corrections: [{
      at: '2027-01-05T09:00:00Z', by: 'bursar1', reason: 'Wrong tuition',
      previous: { snapshot: { secret: 'old-total-1' } },
    }] }) });
    const { body } = await ask(mine());
    assert.deepEqual(body.issued.corrections, [{ at: '2027-01-05T09:00:00Z', reason: 'Wrong tuition' }]);
    assert.equal(JSON.stringify(body).includes('old-total-1'), false);
    assert.equal(JSON.stringify(body).includes('bursar1'), false);
  });

  it('tells a student with an uploaded file about the file, with no fee block', async () => {
    const { snapshot, ...rest } = issuedBuilt();
    start({ [ISSUED]: { ...rest, kind: 'file', file: {
      name: 'circular.pdf', key: 'circulars/2027-01/PN12345/circular.pdf',
      contentType: 'application/pdf', size: 5000,
    } } });
    const { body } = await ask(mine());
    assert.equal(body.issued.kind, 'file');
    assert.deepEqual(body.issued.file, { name: 'circular.pdf', contentType: 'application/pdf', size: 5000 });
    assert.equal(body.class, null);
    assert.equal(body.issued.file.key, undefined);
  });

  it('never shows a draft circular, even if a copy exists', async () => {
    reset({ [ISSUED]: issuedBuilt() }, [['2027-01', published({ status: 'draft' })]]);
    assert.equal((await ask(mine())).status, 404);
  });
});
