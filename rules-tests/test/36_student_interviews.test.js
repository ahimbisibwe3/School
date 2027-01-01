'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { as, anon } = require('./_helpers');

describe('student interview results', () => {
  const path = 'student_interviews/PN12345';
  const interview = (uid, extra = {}) => ({
    result: 'passed', score: 72.5, date: '2027-07-20',
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });

  it('the Registrar and an assistant record and change it; others cannot', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), path), interview('registrar1')));
    await assertSucceeds(setDoc(doc(as('regasst1'), path), interview('regasst1', { score: 80 })));
    await assertFails(setDoc(doc(as('bursar1'), path), interview('bursar1')));
    await assertFails(setDoc(doc(as('tutor1'), path), interview('tutor1')));
    await assertFails(setDoc(doc(as('regasst2'), path), interview('regasst2')));
    await assertFails(setDoc(doc(anon(), path), interview('registrar1')));
  });

  it('needs a pass with a score from 0 to 100, one decimal at most', async () => {
    const db = as('registrar1');
    await assertSucceeds(setDoc(doc(db, path), interview('registrar1', { score: 0 })));
    await assertSucceeds(setDoc(doc(db, path), interview('registrar1', { score: 100 })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { score: 100.5 })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { score: -1 })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { score: 72.25 })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { score: '72' })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { result: 'not_admitted' })));
    await assertFails(setDoc(doc(db, path), interview('registrar1', { grade: 'A' })));
    await assertFails(setDoc(doc(db, path), { result: 'passed', score: 50 })); // no stamp
  });

  it('the Registrar\'s office and the Principal read it; nobody deletes it', async () => {
    await setDoc(doc(as('registrar1'), path), interview('registrar1'));
    await assertSucceeds(getDoc(doc(as('regasst1'), path)));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertFails(getDoc(doc(as('bursar1'), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });
});
