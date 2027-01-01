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
