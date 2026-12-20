'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { as, anon } = require('./_helpers');
const { parentPath, stamp, parent, seed, autoVerifyOff } = require('./_circular_fixtures');

describe('circulars: the semester circular itself', () => {
  it('the senior Bursar creates and edits a draft', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), parentPath), parent('bursar1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), parentPath),
      parent('bursar1', { title: 'January 2027 (corrected)' })));
  });

  it('a Bursar assistant does the same while Auto-verify is on', async () => {
    await assertSucceeds(setDoc(doc(as('bursarasst1'), parentPath), parent('bursarasst1')));
    await assertSucceeds(setDoc(doc(as('bursarasst1'), parentPath),
      parent('bursarasst1', { status: 'published', publishedAt: serverTimestamp() })));
  });

  it('an assistant is refused while Auto-verify is off, and the senior still writes', async () => {
    await autoVerifyOff('bursar');
    await assertFails(setDoc(doc(as('bursarasst1'), parentPath), parent('bursarasst1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), parentPath), parent('bursar1')));
  });

  it('nobody else creates or edits it', async () => {
    for (const uid of ['registrar1', 'principal1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), parentPath), parent(uid)));
    }
    await assertFails(setDoc(doc(anon(), parentPath), parent('bursar1')));
  });

  it('the Bursar, Registrar, assistants and principal level read it', async () => {
    await seed();
    for (const uid of ['bursar1', 'bursarasst1', 'registrar1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), parentPath)));
    }
  });

  it('tutors, strangers and signed-out visitors do not read it', async () => {
    await seed();
    await assertFails(getDoc(doc(as('tutor1'), parentPath)));
    await assertFails(getDoc(doc(as('applicant1'), parentPath)));
    await assertFails(getDoc(doc(anon(), parentPath)));
  });

  it('is created only as a draft, with no publish time', async () => {
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, parentPath),
      parent('bursar1', { status: 'published', publishedAt: serverTimestamp() })));
    await assertFails(setDoc(doc(db, parentPath),
      parent('bursar1', { publishedAt: serverTimestamp() })));
  });

  it('publishes once, then is locked, and never goes back to draft', async () => {
    await seed();
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, parentPath),
      parent('bursar1', { status: 'published', publishedAt: serverTimestamp() })));
    await assertFails(setDoc(doc(db, parentPath), parent('bursar1')));
    await assertFails(setDoc(doc(db, parentPath),
      parent('bursar1', { status: 'published', publishedAt: serverTimestamp(), title: 'Changed' })));
    await assertFails(updateDoc(doc(db, parentPath), { status: 'draft', ...stamp('bursar1') }));
  });

  it('refuses a bad id, a mismatched semester, an unknown field and bad payment details', async () => {
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, 'circulars/2027-13'), parent('bursar1', { semester: '2027-13' })));
    await assertFails(setDoc(doc(db, 'circulars/January'), parent('bursar1', { semester: 'January' })));
    await assertFails(setDoc(doc(db, parentPath), parent('bursar1', { semester: '2027-02' })));
    await assertFails(setDoc(doc(db, parentPath), parent('bursar1', { sneaky: true })));
    await assertFails(setDoc(doc(db, parentPath),
      parent('bursar1', { payment: { schoolPay: true, noCash: true } })));
    await assertFails(setDoc(doc(db, parentPath),
      parent('bursar1', { payment: { ...parent('x').payment, noCash: 'yes' } })));
  });

  it('is never deleted', async () => {
    await seed();
    await assertFails(deleteDoc(doc(as('bursar1'), parentPath)));
    await assertFails(deleteDoc(doc(as('principal1'), parentPath)));
  });
});
