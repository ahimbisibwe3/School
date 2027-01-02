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
  it('the registrar builds a sheet; others cannot, and the id must match', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), sheetPath), sheet('registrar1')));
    await assertFails(setDoc(doc(as('registrar1'), 'coursework_sheets/wrong'), sheet('registrar1')));
    await assertFails(setDoc(doc(as('tutor1'), sheetPath), sheet('tutor1')));
    await assertSucceeds(getDoc(doc(as('principal1'), sheetPath)));
  });
  it('only a tutor assigned to the subject reads its sheet', async () => {
    await seed(null);
    await assertSucceeds(getDoc(doc(as('tutor1'), sheetPath)));
    await assertFails(getDoc(doc(as('tutor3'), sheetPath)));
    await assertFails(getDoc(doc(as('bursar1'), sheetPath)));
  });
  it('an assigned tutor saves a draft for a student on the sheet', async () => {
    await seed(null);
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath), mark('tutor1')));
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { status: 'submitted' })));
  });
  it('a tutor cannot mark another subject, an unlisted student or in another name', async () => {
    await seed(null);
    await assertFails(setDoc(doc(as('tutor3'), markPath), mark('tutor3')));
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor2')));
    await assertFails(setDoc(doc(as('tutor1'), 'tutor_marks/s1_KSNM_2026_999'),
      mark('tutor1', { admissionNumber: 'KSNM/2026/999' })));
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { status: 'accepted' })));
  });
  it('a mark is created only at the ID of its own subject and student', async () => {
    await seed(null);
    for (const id of ['s2_KSNM_2026_001', 's1_KSNM_2026_002', 'anything']) {
      await assertFails(setDoc(doc(as('tutor1'), `tutor_marks/${id}`), mark('tutor1')));
    }
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath), mark('tutor1')));
  });
  it('a submitted mark is locked for the tutor until it is sent back', async () => {
    await seed('submitted');
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { marks: { test: 99 } })));
    await seed('returned', 'Recheck');
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { note: '' })));
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath),
      mark('tutor1', { marks: { test: 70 }, status: 'submitted', note: 'Recheck' })));
  });
  it('the registrar tells a tutor marks were sent back; a tutor cannot', async () => {
    const notice = (uid, to) => ({
      toUid: to, kind: 'marks_returned', title: 'Marks sent back', body: 'Recheck',
      fromUid: uid, fromName: 'R', sensitive: false, createdAt: serverTimestamp(), readAt: null,
    });
    await assertSucceeds(setDoc(doc(as('registrar1'), 'notices/mr1'), notice('registrar1', 'tutor1')));
    await assertFails(setDoc(doc(as('tutor1'), 'notices/mr2'), notice('tutor1', 'registrar1')));
    await assertFails(setDoc(doc(as('principal1'), 'notices/mr3'), notice('principal1', 'tutor1')));
  });
});
