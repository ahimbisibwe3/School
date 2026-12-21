'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { as, anon } = require('./_helpers');
const { stamp, seed, autoVerifyOff, KEY } = require('./_circular_fixtures');

describe('circulars: reminders in the middle of a semester', () => {
  const path = (n = 1) => `circular_reminders/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN12345_${n}`;
  const body = (uid, extra = {}) => ({
    semester: '20270105-1432-class-diplomaExtensionNursing-Y1S2', paymentNumber: 'PN12345', seq: 1, classKey: KEY,
    tuitionOwed: 780000, tuitionBehind: 0,
    requirementsMissing: [{ name: 'Brooms', quantity: '2' }],
    requirementsBehind: [], note: 'Please pay by Friday', sentAt: serverTimestamp(),
    ...stamp(uid), ...extra,
  });

  it('is sent only for a published circular', async () => {
    await seed();
    await assertFails(setDoc(doc(as('bursar1'), path()), body('bursar1')));
    await seed('published');
    await assertSucceeds(setDoc(doc(as('bursar1'), path()), body('bursar1')));
  });

  it('is never changed or deleted, and cannot be sent twice with the same number', async () => {
    await seed('published');
    const db = as('bursar1');
    await setDoc(doc(db, path()), body('bursar1'));
    await assertFails(setDoc(doc(db, path()), body('bursar1', { tuitionOwed: 1 })));
    await assertFails(updateDoc(doc(db, path()), { note: 'x' }));
    await assertFails(deleteDoc(doc(db, path())));
    await assertSucceeds(setDoc(doc(db, path(2)), body('bursar1', { seq: 2 })));
  });

  it('needs something owed, the right id and no unknown fields', async () => {
    await seed('published');
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, path()), body('bursar1', {
      tuitionOwed: 0, requirementsMissing: [],
    })));
    await assertFails(setDoc(doc(db, path()), body('bursar1', { seq: 2 })));
    await assertFails(setDoc(doc(db, path()), body('bursar1', { extra: 1 })));
    await assertFails(setDoc(doc(db, path()), body('bursar1', { tuitionOwed: -5 })));
    await assertFails(setDoc(doc(db, path()), body('bursar1', { note: 'x'.repeat(301) })));
  });

  it('a Bursar assistant sends while Auto-verify is on, not when off', async () => {
    await seed('published');
    await assertSucceeds(setDoc(doc(as('bursarasst1'), path()), body('bursarasst1')));
    await autoVerifyOff('bursar');
    await assertFails(setDoc(doc(as('bursarasst1'), path(2)), body('bursarasst1', { seq: 2 })));
  });

  it('only the Bursar side reads; nobody else writes', async () => {
    await seed('published');
    await setDoc(doc(as('bursar1'), path()), body('bursar1'));
    for (const uid of ['bursar1', 'bursarasst1']) {
      await assertSucceeds(getDoc(doc(as(uid), path())));
    }
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'tutor1', 'askari1', 'director1']) {
      await assertFails(getDoc(doc(as(uid), path())));
      await assertFails(setDoc(doc(as(uid), path(3)), body(uid, { seq: 3 })));
    }
    await assertFails(getDoc(doc(anon(), path())));
  });
});
