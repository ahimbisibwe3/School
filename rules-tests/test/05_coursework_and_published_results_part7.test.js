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

describe('tutor coursework marks', () => {
  const sheetPath = 'coursework_sheets/s1_34';
  const markPath = 'tutor_marks/s1_KSNM_2026_001';
  const sheet = (uid, extra = {}) => ({
    subjectId: 's1', subjectName: 'Anatomy', programType: 'certificateNursing',
    year: 1, semester: 1, setNumber: 34, setKey: '34',
    roster: [{ admissionNumber: 'KSNM/2026/001', name: 'A' }],
    admissionNumbers: ['KSNM/2026/001'],
    components: [{ key: 'test', label: 'Test', max: 100 }],
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const mark = (uid, extra = {}) => ({
    admissionNumber: 'KSNM/2026/001', subjectId: 's1', sheet: 's1_34',
    tutorId: uid, marks: { test: 60 }, status: 'draft', note: '',
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const seed = async (status, note = '') => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, sheetPath), sheet('registrar1', { updatedAt: new Date() }));
      if (status) {
        await setDoc(doc(db, markPath), mark('tutor1', { status, note, updatedAt: new Date() }));
      }
    });
  };
  it('the registrar sends marks back with a note, corrects them and logs the edit', async () => {
    await seed('submitted');
    await assertSucceeds(setDoc(doc(as('registrar1'), markPath),
      mark('registrar1', { tutorId: 'tutor1', status: 'returned', note: 'Recheck' })));
    await assertSucceeds(setDoc(doc(as('registrar1'), `${markPath}/edits/e1`), {
      before: { test: 60 }, after: { test: 65 }, reason: 'Added up wrongly',
      updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(as('registrar1'), `${markPath}/edits/e2`), {
      before: {}, after: {}, reason: '', updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(as('tutor1'), `${markPath}/edits/e3`), {
      before: {}, after: {}, reason: 'Because', updatedBy: 'tutor1', updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as('principal1'), `${markPath}/edits/e1`)));
    await assertFails(deleteDoc(doc(as('registrar1'), markPath)));
  });
});
