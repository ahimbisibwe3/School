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

describe('saved class tuition', () => {
  const saved = (uid, extra = {}) => ({
    programType: 'certificateNursing', year: 1, semester: 2, tuition: 1500000,
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const path = 'class_tuition/certificateNursing_Y1S2';
  it('the bursar saves and edits it; the principal level and registrar read it', async () => {
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1', { tuition: 1600000 })));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('deputy1'), path)));
    await assertSucceeds(getDoc(doc(as('registrar1'), path)));
  });
  it('the bursar saves lines, requirements and auto-confirm', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1', {
      lines: [{ name: 'Tuition', amount: 1000000 }],
      requirements: [{ id: 'a', name: 'Reams', quantity: '3' }],
      autoConfirm: true,
    })));
    for (const bad of [{ lines: [] }, { lines: 'x' }, { requirements: 'x' }, { autoConfirm: 'yes' }]) {
      await assertFails(setDoc(doc(as('bursar1'), path), saved('bursar1', bad)));
    }
  });
  it('keeps the history of changes: the bursar adds entries; others read; nobody edits', async () => {
    const entry = (uid, extra = {}) => ({
      before: null,
      after: { tuition: 1500000, lines: [], requirements: [], autoConfirm: false },
      changedBy: uid, changedAt: serverTimestamp(), ...extra,
    });
    const log = `${path}/changes/c1`;
    await assertSucceeds(setDoc(doc(as('bursar1'), log), entry('bursar1')));
    for (const uid of ['principal1', 'deputy1', 'bursarasst1']) {
      await assertSucceeds(getDoc(doc(as(uid), log)));
    }
    for (const db of [anon(), as('tutor1'), as('registrar1'), as('regasst1')]) {
      await assertFails(getDoc(doc(db, log)));
    }
    // Not for someone else, with extra fields, or without the after state.
    await assertFails(setDoc(doc(as('bursar1'), `${path}/changes/c2`), entry('regasst1')));
    await assertFails(setDoc(doc(as('bursar1'), `${path}/changes/c3`), entry('bursar1', { note: 'x' })));
    await assertFails(setDoc(doc(as('bursar1'), `${path}/changes/c4`), entry('bursar1', { after: 'x' })));
    // The signer's name may be kept, as a short string.
    await assertSucceeds(setDoc(doc(as('bursar1'), `${path}/changes/c7`), entry('bursar1', { changedByName: 'A Bursar' })));
    await assertFails(setDoc(doc(as('bursar1'), `${path}/changes/c8`), entry('bursar1', { changedByName: 5 })));
    await assertFails(setDoc(doc(as('bursar1'), `${path}/changes/c9`), entry('bursar1', { changedByName: 'x'.repeat(101) })));
    for (const uid of ['principal1', 'registrar1', 'regasst1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), `${path}/changes/c5`), entry(uid)));
    }
    // A Bursar assistant adds entries under their own uid, like the Bursar.
    await assertSucceeds(setDoc(doc(as('bursarasst1'), `${path}/changes/c6`), entry('bursarasst1')));
    // An entry is never changed or removed, even by the bursar.
    await assertFails(setDoc(doc(as('bursar1'), log), entry('bursar1', { before: null })));
    await assertFails(deleteDoc(doc(as('bursar1'), log)));
  });
  it('nobody else saves it, and strangers do not read it', async () => {
    for (const uid of ['principal1', 'deputy1', 'registrar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), saved(uid)));
    }
    for (const db of [anon(), as('tutor1')]) {
      await assertFails(getDoc(doc(db, path)));
    }
  });
});
