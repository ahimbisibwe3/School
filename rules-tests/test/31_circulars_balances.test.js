'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');
const { as } = require('./_helpers');
const { stamp, seed, autoVerifyOff } = require('./_circular_fixtures');

describe('circulars: what a student owes from before', () => {
  const path = 'circular_balances/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN12345';
  const owes = (uid, extra = {}) => ({
    semester: '20270105-1432-class-diplomaExtensionNursing-Y1S2',
    paymentNumber: 'PN12345',
    tuitionClear: false,
    tuitionBehind: 300000,
    requirementsClear: false,
    requirementsBehind: [{ name: 'Surgical gloves', quantity: 1 }],
    ...stamp(uid),
    ...extra,
  });
  const clear = (uid) => owes(uid, {
    tuitionClear: true,
    tuitionBehind: 0,
    requirementsClear: true,
    requirementsBehind: [],
  });

  it('the Bursar records a student who owes, and one who owes nothing', async () => {
    await seed();
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, path), owes('bursar1')));
    await assertSucceeds(setDoc(doc(db, path), clear('bursar1')));
    await assertSucceeds(deleteDoc(doc(db, path)));
  });

  it('a Bursar assistant does the same while Auto-verify is on, not when off', async () => {
    await seed();
    await assertSucceeds(setDoc(doc(as('bursarasst1'), path), owes('bursarasst1')));
    await autoVerifyOff('bursar');
    await assertFails(setDoc(doc(as('bursarasst1'), path), clear('bursarasst1')));
    await assertFails(deleteDoc(doc(as('bursarasst1'), path)));
  });

  it('is locked once the circular is published, and needs a circular', async () => {
    await assertFails(setDoc(doc(as('bursar1'), path), owes('bursar1')));
    await seed('published');
    await assertFails(setDoc(doc(as('bursar1'), path), owes('bursar1')));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
  });

  it('a ticked box carries nothing, an unticked box carries something', async () => {
    await seed();
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, path), owes('bursar1', { tuitionClear: true })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { tuitionBehind: 0 })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { requirementsClear: true })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { requirementsBehind: [] })));
    await assertSucceeds(setDoc(doc(db, path), owes('bursar1', {
      tuitionClear: true, tuitionBehind: 0,
    })));
  });

  it('refuses a negative or fractional amount, a long list, a wrong id and unknown fields', async () => {
    await seed();
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, path), owes('bursar1', { tuitionBehind: -5 })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { tuitionBehind: 10.5 })));
    const many = Array.from({ length: 41 }, (_, i) => ({ name: `Item ${i}`, quantity: 1 }));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { requirementsBehind: many })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { paymentNumber: 'OTHER123' })));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { semester: '2027-02' })));
    await assertFails(setDoc(doc(db, 'circular_balances/20270105-1432-class-diplomaExtensionNursing-Y1S2_pn'), owes('bursar1')));
    await assertFails(setDoc(doc(db, path), owes('bursar1', { sneaky: 1 })));
  });

  it('is read by the Bursar side only', async () => {
    await seed();
    await setDoc(doc(as('bursar1'), path), owes('bursar1'));
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(getDoc(doc(as('bursarasst1'), path)));
    for (const uid of ['registrar1', 'principal1', 'tutor1']) {
      await assertFails(getDoc(doc(as(uid), path)));
    }
  });
});
