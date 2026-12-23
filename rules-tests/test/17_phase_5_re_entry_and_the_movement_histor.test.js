'use strict';

const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  writeBatch,
  deleteField,
} = require('firebase/firestore');
const {
  env,
  numberKey,
  admitStudent,
  as,
  student,
} = require('./_helpers');

describe('Phase 5: re-entry and the movement history', () => {
  const r = () => as('registrar1');
  const person = 'pers1';
  const movePath = (id) => `student_movements/${person}/events/${id}`;
  const move = (extra = {}, uid = 'registrar1') => ({
    kind: 'pushback', personId: person, studentName: 'Stu',
    fromNumber: 'ADM-JULY26-CN-009', toNumber: 'ADM-JAN27-CN-004',
    fromSet: 15, toSet: 15.5, toYear: 1, toSemester: 1,
    reason: '3 papers failed or missed in the semester.',
    createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const reentry = (extra = {}) => ({
    personId: person, reentryOf: person, admissionNumber: 'ADM-JAN27-CN-004',
    name: 'Stu', status: 'active', intake: 'JAN27', setNumber: 15.5,
    programType: 'certificateNursing', year: 1, semester: 1, ...extra,
  });

  const OLD_NUMBER = 'ADM-JULY26-CN-009';
  const NEW_NUMBER = 'ADM-JAN27-CN-004';
  const closing = (extra = {}) => ({ status: 'archived', movedTo: NEW_NUMBER, ...extra });
  // A re-entry is one batch: the new record, and the old one closed.
  const reenterBatch = async (db, newId, newDoc, close = closing(), oldId = person, extraWrites = () => {}) => {
    const batch = writeBatch(db);
    batch.set(doc(db, `students/${newId}`), newDoc);
    if (typeof newDoc.admissionNumber === 'string') {
      batch.set(doc(db, `admission_numbers/${numberKey(newDoc.admissionNumber)}`),
        { admissionNumber: newDoc.admissionNumber, studentId: newId });
    }
    // The closed record names the new one, unless a test says otherwise.
    if (close) batch.update(doc(db, `students/${oldId}`), { movedToId: newId, ...close });
    extraWrites(batch, db);
    return batch.commit();
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      // The new intake is closed: a re-entry may still join it.
      await setDoc(doc(db, 'intakes/JAN27'), { label: 'JAN27', admissionOpen: false, uhpabVerified: true, sets: { certificate: 16 } });
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: OLD_NUMBER, name: 'Stu', programType: 'certificateNursing', status: 'pushedBack', intake: 'JULY26', setNumber: 15 });
      await setDoc(doc(db, 'students/other'), { personId: 'other', admissionNumber: 'ADM-JULY26-CN-010', name: 'Other', programType: 'certificateNursing', status: 'active', intake: 'JULY26' });
      await setDoc(doc(db, 'students/legacy'), { admissionNumber: 'ADM-JULY25-CN-001', name: 'Legacy', programType: 'certificateNursing', status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 1, intake: 'JULY25' });
    });
  });

  it('only the Registrar (or an assistant, see below) re-enters a held student, into an existing intake', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1']) {
      await assertFails(reenterBatch(as(uid), 'n1', reentry()));
    }
    await assertFails(reenterBatch(r(), 'n2', reentry({ intake: 'NOPE' })));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });

  it('the new record must point at a held record of the same person', async () => {
    // Someone else's record, an active record, a missing record, no link.
    await assertFails(reenterBatch(r(), 'n3', reentry({ reentryOf: 'other' })));
    await assertFails(reenterBatch(r(), 'n4', reentry({ personId: 'other', reentryOf: person })));
    await assertFails(reenterBatch(r(), 'n5', reentry({ reentryOf: 'gone' })));
    await assertFails(reenterBatch(r(), 'n6', reentry({ reentryOf: 7 })));
    // It starts active.
    await assertFails(reenterBatch(r(), 'n7', reentry({ status: 'retake' })));
  });

  it('a record from before person links re-enters too', async () => {
    await assertSucceeds(reenterBatch(r(), 'n8',
      reentry({ personId: 'legacy', reentryOf: 'legacy', name: 'Legacy', admissionNumber: 'ADM-JAN27-CN-005' }),
      closing({ movedTo: 'ADM-JAN27-CN-005' }), 'legacy'));
  });

  it('an ordinary admission to a closed intake is still refused', async () => {
    const admit = { personId: 'n9', admissionNumber: 'ADM-JAN27-CN-006', name: 'New', status: 'active', intake: 'JAN27' };
    await assertFails(admitStudent(doc(r(), 'students/n9'), admit));
  });

  it('the old record must be closed in the same batch, pointing at the new number', async () => {
    // Created alone, the old record would stay held.
    await assertFails(admitStudent(doc(r(), 'students/n1'), reentry()));
    await assertFails(reenterBatch(r(), 'n1', reentry(), null));
    // Closed to a different number, or to a different status.
    await assertFails(reenterBatch(r(), 'n1', reentry(), closing({ movedTo: 'ADM-JAN27-CN-099' })));
    await assertFails(reenterBatch(r(), 'n1', reentry(), closing({ status: 'suspended' })));
    await assertFails(reenterBatch(r(), 'n1', reentry(), { status: 'archived' }));
    // Closing the old record alone, even by an assistant, is refused.
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), closing()));
    await assertFails(updateDoc(doc(r(), `students/${person}`), { movedTo: 7 }));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });

  it('a held record is re-entered once only', async () => {
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
    await assertFails(reenterBatch(r(), 'n2', reentry({ admissionNumber: 'ADM-JAN27-CN-007' }),
      closing({ movedTo: 'ADM-JAN27-CN-007' })));
  });

  it('the name and programme must match and the number must be new', async () => {
    await assertFails(reenterBatch(r(), 'n1', reentry({ name: 'Someone Else' })));
    await assertFails(reenterBatch(r(), 'n1', reentry({ programType: 'certificateMidwifery' })));
    await assertFails(reenterBatch(r(), 'n1', reentry({ admissionNumber: OLD_NUMBER }), closing({ movedTo: OLD_NUMBER })));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });

  it('a closed record is frozen', async () => {
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
    const old = doc(r(), `students/${person}`);
    await assertFails(updateDoc(old, { status: 'pushedBack' }));
    await assertFails(updateDoc(old, { status: 'active' }));
    await assertFails(updateDoc(old, { movedTo: 'ADM-JAN27-CN-099' }));
    await assertFails(updateDoc(old, { setNumber: 16 }));
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), { setNumber: 16 }));
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), { htin: 'N123456' }));
  });

  it('movedTo and reentryOf are set only by a re-entry', async () => {
    // An ordinary admission cannot carry either, even to an open intake.
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'intakes/OPEN1'), { label: 'OPEN1', admissionOpen: true, uhpabVerified: true, sets: { certificate: 17 } });
    });
    const admit = { personId: 'a1', admissionNumber: 'ADM-OPEN1-CN-001', name: 'New', status: 'active', intake: 'OPEN1' };
    await assertSucceeds(admitStudent(doc(r(), 'students/a1'), admit));
    await assertFails(admitStudent(doc(r(), 'students/a2'), { ...admit, personId: 'a2', admissionNumber: 'ADM-OPEN1-CN-002', reentryOf: person }));
    await assertFails(admitStudent(doc(r(), 'students/a3'), { ...admit, personId: 'a3', admissionNumber: 'ADM-OPEN1-CN-003', movedTo: 'ADM-OPEN1-CN-009' }));
    // A re-entry's new record has no movedTo of its own.
    await assertFails(reenterBatch(r(), 'n1', reentry({ movedTo: 'ADM-JAN27-CN-050' })));
    // Neither can be set or changed later on a record that is not being closed.
    await assertFails(updateDoc(doc(r(), 'students/other'), { movedTo: 'ADM-JAN27-CN-004' }));
    await assertFails(updateDoc(doc(r(), 'students/other'), { reentryOf: person }));
    await assertFails(updateDoc(doc(r(), `students/${person}`), { reentryOf: 'other' }));
    // Closing needs a held record: an active one is not closed this way.
    await assertFails(updateDoc(doc(r(), 'students/other'), closing()));
  });

  it('a record is never closed without the new record made with it', async () => {
    const old = doc(r(), `students/${person}`);
    // Closed on its own, pointing at a record that does not exist or is not its replacement.
    await assertFails(updateDoc(old, closing({ movedToId: 'n1' })));
    await assertFails(updateDoc(old, closing({ movedToId: 'other' })));
    // Closed with a new record that points at a different old record.
    await assertFails(reenterBatch(r(), 'n1', reentry({ reentryOf: 'legacy', personId: 'legacy' })));
    // The new record names the old one but the old one names another.
    await assertFails(reenterBatch(r(), 'n1', reentry(), closing({ movedToId: 'elsewhere' })));
    // Neither side can be written alone.
    await assertFails(reenterBatch(r(), 'n1', reentry(), null));
    // Nothing was written, so the student can still be re-entered.
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });

  it('movedToId is set only by closing a record for a re-entry', async () => {
    await assertFails(updateDoc(doc(r(), 'students/other'), { movedToId: 'n1' }));
    await assertFails(updateDoc(doc(r(), `students/${person}`), { movedToId: 'n1' }));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'intakes/OPEN1'), { label: 'OPEN1', admissionOpen: true, uhpabVerified: true, sets: { certificate: 17 } });
    });
    const admit = { personId: 'a9', admissionNumber: 'ADM-OPEN1-CN-009', name: 'New', status: 'active', intake: 'OPEN1' };
    // The same admission is fine without the field and refused with it.
    await assertSucceeds(admitStudent(doc(r(), 'students/a8'), { ...admit, personId: 'a8', admissionNumber: 'ADM-OPEN1-CN-008' }));
    await assertFails(admitStudent(doc(r(), 'students/a9'), { ...admit, movedToId: 'n1' }));
    await assertFails(reenterBatch(r(), 'n1', reentry({ movedToId: 'x' })));
  });

  it('the bio data goes to the new number in the re-entry batch', async () => {
    const bio = { dateOfBirth: '2001-03-27', district: 'Gulu', village: 'Layibi', primarySchool: 'Layibi P/S', secondarySchool: 'Gulu High', updatedBy: 'registrar1', updatedAt: serverTimestamp() };
    await assertSucceeds(reenterBatch(r(), 'n1', reentry(), closing(), person,
      (batch, db) => batch.set(doc(db, `student_bio/N_${NEW_NUMBER}`), bio)));
    const copied = (await getDoc(doc(r(), `student_bio/N_${NEW_NUMBER}`))).data();
    assert.strictEqual(copied.dateOfBirth, '2001-03-27');
  });

  it('a transfer out or a termination is written with its history line', async () => {
    const w = r();
    const leaving = (id, status, extra, entry) => {
      const batch = writeBatch(w);
      const pid = id === 'other' ? 'other' : person;
      batch.update(doc(w, `students/${id}`), { status, leaveReason: deleteField(), leaveSemesters: deleteField(), ...extra });
      batch.set(doc(w, `student_movements/${pid}/events/l-${id}`), {
        personId: pid, studentName: 'Stu', fromNumber: 'ADM-JULY26-CN-009',
        fromSet: 15, createdBy: 'registrar1', createdAt: serverTimestamp(), ...entry,
      });
      return batch;
    };
    // The letter reference is required, and is the reason on the line.
    await assertFails(leaving(person, 'transferredOut', {}, { kind: 'transferOut', reason: 'UHPAB letter' }).commit());
    await assertSucceeds(leaving(person, 'transferredOut', { transferLetter: 'U/12/2027' },
      { kind: 'transferOut', reason: 'UHPAB letter U/12/2027' }).commit());
    await assertSucceeds(leaving('other', 'courseTerminated', {},
      { kind: 'termination', reason: 'Terminated by the Registrar.', fromNumber: 'ADM-JULY26-CN-010' }).commit());
    // The secretary cannot change anything else beside a status.
    const secretary = as('regasst1');
    const a = writeBatch(secretary);
    a.update(doc(secretary, 'students/legacy'), { status: 'suspended', name: 'Renamed' });
    await assertFails(a.commit());
  });

  it('the movement history is written once by the Registrar (or an assistant) and read by staff', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'askari1']) {
      await assertFails(setDoc(doc(as(uid), movePath('m1')), move({}, uid)));
    }
    await assertSucceeds(setDoc(doc(r(), movePath('m1')), move()));
    await assertFails(updateDoc(doc(r(), movePath('m1')), { reason: 'Changed' }));
    await assertFails(deleteDoc(doc(r(), movePath('m1'))));
    for (const uid of ['registrar1', 'regasst1', 'principal1']) {
      await assertSucceeds(getDoc(doc(as(uid), movePath('m1'))));
    }
    for (const uid of ['bursar1', 'tutor1', 'askari1']) {
      await assertFails(getDoc(doc(as(uid), movePath('m1'))));
    }
  });

  it('a movement must be well formed', async () => {
    await assertFails(setDoc(doc(r(), movePath('m2')), move({ kind: 'promotion' })));
    await assertFails(setDoc(doc(r(), movePath('m3')), move({ personId: 'other' })));
    await assertFails(setDoc(doc(r(), movePath('m4')), move({ reason: '' })));
    await assertFails(setDoc(doc(r(), movePath('m5')), move({ toSet: 0 })));
    await assertFails(setDoc(doc(r(), movePath('m6')), move({ extra: 'x' })));
    await assertFails(setDoc(doc(r(), movePath('m7')), move({}, 'registrar2')));
    // A transfer out has no new number.
    const out = move({ kind: 'transferOut', reason: 'UHPAB letter U/12/2027' });
    for (const k of ['toNumber', 'fromSet', 'toSet', 'toYear', 'toSemester']) delete out[k];
    await assertSucceeds(setDoc(doc(r(), movePath('m8')), out));
  });
});
