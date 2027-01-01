'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
} = require('firebase/firestore');

const {
  env,
  newStaff,
  numberKey,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 5, students: the Registrar\'s assistants', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const OLD_NUMBER = 'ADM-JULY26-CN-009';
  const NEW_NUMBER = 'ADM-JAN27-CN-004';
  const person = 'pers1';
  const newIntake = (label = 'JAN28') => ({
    label, admissionOpen: true, uhpabVerified: false, sets: {},
    createdBy: 'regasst1', createdAt: serverTimestamp(),
  });
  const admit = (extra = {}) => ({
    personId: 'a1', admissionNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', setNumber: 15, ...extra,
  });
  const reentry = () => ({
    personId: person, reentryOf: person, admissionNumber: NEW_NUMBER,
    name: 'Stu', status: 'active', intake: 'JAN27', setNumber: 15.5,
    programType: 'certificateNursing', year: 1, semester: 1,
  });
  const bio = (uid) => ({
    dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
    primarySchool: 'P', secondarySchool: 'S', ...stamp(uid),
  });
  const movement = (uid) => ({
    kind: 'pushback', personId: person, studentName: 'Stu', fromNumber: OLD_NUMBER,
    toNumber: NEW_NUMBER, fromSet: 15, toSet: 15.5, toYear: 1, toSemester: 1,
    reason: 'Papers failed.', createdBy: uid, createdAt: serverTimestamp(),
  });
  // One batch, as the app does it.
  const reenter = (uid) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'students/n1'), reentry());
    batch.set(doc(db, `admission_numbers/${numberKey(NEW_NUMBER)}`), { admissionNumber: NEW_NUMBER, studentId: 'n1' });
    batch.set(doc(db, `student_bio/N_${NEW_NUMBER}`), bio(uid));
    batch.update(doc(db, `students/${person}`), { status: 'archived', movedTo: NEW_NUMBER, movedToId: 'n1' });
    batch.set(doc(db, `student_movements/${person}/events/m1`), movement(uid));
    return batch.commit();
  };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'intakes/JULY26'), { label: 'JULY26', admissionOpen: true, uhpabVerified: false, sets: {} });
      await setDoc(doc(db, 'intakes/JAN27'), { label: 'JAN27', admissionOpen: false, uhpabVerified: true, sets: { certificate: 16 } });
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: OLD_NUMBER, name: 'Stu', programType: 'certificateNursing', status: 'pushedBack', intake: 'JULY26', setNumber: 15 });
    });
  });
  it('an assistant may create and edit a student bio', async () => {
    await assertSucceeds(setDoc(doc(as('regasst1'), 'student_bio/PN12345'), bio('regasst1')));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'student_bio/PN12345'), { district: 'Kampala', ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'student_bio/PN12345'), { district: 'Kampala', ...stamp('registrar1') }));
  });
  it('with the Registrar\'s Auto-verify off, none of these writes is allowed to an assistant', async () => {
    await switches({ registrar: false });
    const a = as('regasst1');
    await assertFails(setDoc(doc(a, 'intakes/JAN28'), newIntake()));
    await assertFails(updateDoc(doc(a, 'intakes/JULY26'), { admissionOpen: false, ...stamp('regasst1') }));
    await assertFails(updateDoc(doc(a, 'intakes/JULY26'), { sets: { certificate: 17 }, ...stamp('regasst1') }));
    await assertFails(admitStudent(doc(a, 'students/a1'), admit()));
    await assertFails(reenter('regasst1'));
    await assertFails(setDoc(doc(a, 'student_bio/PN12345'), bio('regasst1')));
    await assertFails(setDoc(doc(a, `student_movements/${person}/events/m1`), movement('regasst1')));
    // The Registrar still can.
    await assertSucceeds(admitStudent(doc(as('registrar1'), 'students/a1'), admit()));
    await assertSucceeds(reenter('registrar1'));
  });
});
