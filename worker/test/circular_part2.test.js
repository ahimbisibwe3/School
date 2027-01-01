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

describe('student circular: reminders', () => {
  const reminder = (n, code = 'PN12345', semester = '2027-01', extra = {}) => ({
    [`circular_reminders/${semester}_${code}_${n}`]: {
      semester, paymentNumber: code, seq: n, classKey: 'certificateNursing_Y1S2',
      sentAt: `2027-02-0${n}T08:00:00Z`, tuitionOwed: 780000 - n, tuitionBehind: 0,
      requirementsMissing: [{ name: 'Brooms', quantity: '2' }], requirementsBehind: [],
      note: 'Please pay by Friday', updatedBy: 'bursar1', ...extra,
    },
  });

  it('shows his own reminders, oldest first, and nobody else\'s', async () => {
    reset({
      [ISSUED]: issuedBuilt(), ...reminder(2), ...reminder(1),
      ...reminder(1, 'PN99999'), ...reminder(1, 'PN12345', '2026-09'),
    }, [['2027-01', published()]]);
    const { body } = await ask(mine());
    assert.deepEqual(body.reminders.map((r) => r.seq), [1, 2]);
    assert.equal(body.reminders[0].tuitionOwed, 779999);
    assert.equal(body.reminders[0].requirementsMissing[0].name, 'Brooms');
    assert.equal(JSON.stringify(body).includes('PN99999'), false);
    assert.equal(JSON.stringify(body).includes('bursar1'), false);
  });

  it('has an empty list when none was sent', async () => {
    reset({ [ISSUED]: issuedBuilt() }, [['2027-01', published()]]);
    assert.deepEqual((await ask(mine())).body.reminders, []);
  });
});

describe('student circular: which one he is shown', () => {
  const CLASS_ID = '20270105-1432-class-certificateNursing-Y1S2';
  const SET_ID = '20270105-1500-set-6';
  const STUDENT_ID = '20270106-0900-student-PN12345';
  const given = (id, title) => ({
    [`circular_issued/${id}_PN12345`]: {
      ...issuedBuilt(), semester: id, snapshot: { ...issuedBuilt().snapshot, title },
    },
  });
  const heads = (...list) => list.map(([id, scope, at]) => [id, published({ scope, publishedAt: at })]);

  it('shows his own circular over his class and set, then the class over the set', async () => {
    reset(
      { ...given(CLASS_ID, 'Class'), ...given(SET_ID, 'Set'), ...given(STUDENT_ID, 'Mine') },
      heads([CLASS_ID, 'class', '2027-01-05T10:00:00Z'], [SET_ID, 'set', '2027-01-06T10:00:00Z'],
        [STUDENT_ID, 'student', '2027-01-04T10:00:00Z']),
    );
    assert.equal((await ask(mine())).body.circular.title, 'Mine');
    reset(
      { ...given(CLASS_ID, 'Class'), ...given(SET_ID, 'Set') },
      heads([CLASS_ID, 'class', '2027-01-05T10:00:00Z'], [SET_ID, 'set', '2027-01-06T10:00:00Z']),
    );
    assert.equal((await ask(mine())).body.circular.title, 'Class');
  });

  it('never shows a circular he was not given, or one that is still a draft', async () => {
    reset(
      { ...given(CLASS_ID, 'Class') },
      [[CLASS_ID, published({ scope: 'class', status: 'draft' })],
        [STUDENT_ID, published({ scope: 'student' })]],
    );
    assert.equal((await ask(mine())).status, 404);
  });
});
