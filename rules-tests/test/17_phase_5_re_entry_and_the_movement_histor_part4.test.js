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
});
