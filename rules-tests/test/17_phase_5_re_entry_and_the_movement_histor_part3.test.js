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
});
