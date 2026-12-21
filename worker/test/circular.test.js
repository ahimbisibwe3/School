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
