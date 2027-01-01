'use strict';
const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
  deleteField,
  arrayUnion,
  arrayRemove,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('coursework and published results', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const marks = { practical: 8, assignments: 4, tests: 4.5, clinical: 7, recordBook: 6 };
  const draft = (uid, extra = {}) => ({
    admissionNumber: 'ABC/1', subjectId: 's1', subjectName: 'CN 111 Anatomy', programType: 'certificateNursing',
    year: 1, semester: 1, marks, published: false, pendingChanges: false, ...stamp(uid), ...extra,
  });
  const result = (uid, subjects) => ({ admissionNumber: 'ABC/1', subjects, ...stamp(uid) });
  // What the app does: replace one course unit and keep the others.
  const setUnit = (db, id, value) =>
    setDoc(doc(db, 'student_results/ABC_1'), result('registrar1', { [id]: value }), {
      mergeFields: ['admissionNumber', `subjects.${id}`, 'updatedBy', 'updatedAt'],
    });
  it('the registrar saves drafts, complete or not', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1', { marks: { tests: 3 } })));
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'coursework'), where('subjectId', '==', 's1'))));
    await assertSucceeds(getDoc(doc(as('principal1'), 'coursework/s1_ABC_1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'coursework/s1_ABC_1')));
  });
  it('a record with the Registrar\'s own parts is accepted and checked for shape', async () => {
    const own = { components: [{ key: 'test', label: 'Test', max: 100 }], passPercent: 55, percent: 61.5, grade: 'C' };
    const db = as('registrar1');
    await assertSucceeds(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, passPercent: 0 })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, components: [] })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, grade: 5 })));
  });
  it('marks outside their weight are rejected', async () => {
    for (const bad of [{ tests: 6 }, { practical: 11 }, { clinical: -1 }, { recordBook: '5' }, { exam: 3 }]) {
      await assertFails(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1', { marks: bad })));
    }
  });
  it('only the registrar writes coursework and results', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'coursework/s1_ABC_1'), draft(uid)));
      await assertFails(setDoc(doc(as(uid), 'student_results/ABC_1'), result(uid, {})));
    }
    await assertFails(setDoc(doc(anon(), 'student_results/ABC_1'), result('x', {})));
  });
  it('drafts are hidden from students, tutors and the bursar', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertFails(getDoc(doc(anon(), 'coursework/s1_ABC_1')));
    await assertFails(getDoc(doc(as('tutor1'), 'coursework/s1_ABC_1')));
    await assertFails(getDoc(doc(as('bursar1'), 'coursework/s1_ABC_1')));
    await assertFails(getDocs(query(collection(anon(), 'coursework'), where('admissionNumber', '==', 'ABC/1'))));
  });
  it('staff open results by key but nobody lists them', async () => {
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_results/NOTHING_YET')));
    await assertSucceeds(setUnit(as('registrar1'), 's1', { marks }));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_results/ABC_1')));
    await assertFails(getDoc(doc(anon(), 'student_results/ABC_1')));
    await assertFails(getDocs(collection(anon(), 'student_results')));
    await assertFails(getDocs(collection(as('registrar1'), 'student_results')));
  });
  it('publishing and recalling one unit leaves the others', async () => {
    const db = as('registrar1');
    await assertSucceeds(setUnit(db, 's1', { marks }));
    await assertSucceeds(setUnit(db, 's2', { marks }));
    await assertSucceeds(setUnit(db, 's1', deleteField()));
    const saved = (await getDoc(doc(as('registrar1'), 'student_results/ABC_1'))).data();
    assert.deepStrictEqual(Object.keys(saved.subjects), ['s2']);
  });
  it('nothing can be deleted', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertSucceeds(setUnit(as('registrar1'), 's1', { marks }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'coursework/s1_ABC_1')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_results/ABC_1')));
  });
});
