'use strict';
const path = require('path');
const assert = require('assert');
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
  query,
  where,
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  newStaff,
  newPost,
  newTimetable,
  as,
  anon,
} = require('./_helpers');

describe('attendance', () => {
  const record = (uid, units) => ({ admissionNumber: 'ABC/1', units, updatedBy: uid, updatedAt: serverTimestamp() });
  const set = (uid, id, value) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'), record(uid, { [id]: value }), {
      mergeFields: ['admissionNumber', `units.${id}`, 'updatedBy', 'updatedAt'],
    });
  const unit = { subjectName: 'CN 111', year: 1, semester: 1, percent: 90 };
  // What the app asks for: everyone with a record in one course unit.
  const inUnit = (db, id) =>
    getDocs(query(collection(db, 'student_attendance'), where(`units.${id}.year`, '>', 0)));

  it('the registrar records and removes one course unit at a time', async () => {
    await assertSucceeds(set('registrar1', 's1', unit));
    await assertSucceeds(set('registrar1', 's2', unit));
    assert.strictEqual((await inUnit(as('registrar1'), 's1')).size, 1);
    await assertSucceeds(set('registrar1', 's1', deleteField()));
    assert.strictEqual((await inUnit(as('registrar1'), 's1')).size, 0);
    assert.strictEqual((await inUnit(as('principal1'), 's2')).size, 1);
  });

  it('only the registrar writes', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(set(uid, 's1', unit));
    }
    await assertFails(setDoc(doc(anon(), 'student_attendance/ABC_1'), record('x', {})));
  });

  it('staff open it by key; only staff search; nothing is deleted', async () => {
    await assertSucceeds(set('registrar1', 's1', unit));
    await assertFails(getDoc(doc(anon(), 'student_attendance/ABC_1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_attendance/ABC_1')));
    await assertFails(inUnit(anon(), 's1'));
    await assertFails(inUnit(as('tutor1'), 's1'));
    await assertFails(inUnit(as('bursar1'), 's1'));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_attendance/ABC_1')));
  });
});

describe('result slip and transcript template', () => {
  const template = (uid, extra = {}) => ({
    schoolName: 'CONFIGSCH', motto: '', address: '', contact: '', accreditation: '', slipTitle: 'Slip',
    transcriptTitle: 'Transcript', signatory1: 'Registrar', signatory2: 'Principal', footer: '',
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const path = 'settings/documents';

  it('the registrar edits it and the principal level reads it', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), path), template('registrar1')));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('deputy1'), path)));
  });

  it('nobody else edits it, and strangers do not read it', async () => {
    for (const uid of ['principal1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), path), template(uid)));
    }
    await assertFails(getDoc(doc(anon(), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
  });

  it('rejects long, missing or extra fields and deletion', async () => {
    const write = (data) => setDoc(doc(as('registrar1'), path), data);
    await assertFails(write(template('registrar1', { footer: 'x'.repeat(201) })));
    await assertFails(write(template('registrar1', { address: 5 })));
    await assertFails(write(template('registrar1', { logo: 'x' })));
    const { footer, ...missing } = template('registrar1');
    await assertFails(write(missing));
    await assertSucceeds(write(template('registrar1')));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });
});
