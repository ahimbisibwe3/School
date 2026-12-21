'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');
const { as } = require('./_helpers');
const { stamp } = require('./_circular_fixtures');

describe('circulars: requirements received', () => {
  const path = 'circular_receipts/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN12345';
  const record = (uid, extra = {}) => ({ items: { r1: true, r2: false }, ...stamp(uid), ...extra });

  it('the senior Bursar records what a student brought; the Bursar side reads it', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), path), record('bursar1')));
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(getDoc(doc(as('bursarasst1'), path)));
  });

  it('nobody else reads or writes it', async () => {
    for (const uid of ['principal1', 'registrar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), record(uid)));
      await assertFails(getDoc(doc(as(uid), path)));
    }
  });

  it('needs a real id and a map of items, with no unknown fields', async () => {
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, 'circular_receipts/January_PN12345'), record('bursar1')));
    await assertFails(setDoc(doc(db, 'circular_receipts/20270105-1432-class-diplomaExtensionNursing-Y1S2_pn'), record('bursar1')));
    await assertFails(setDoc(doc(db, path), record('bursar1', { items: 'all' })));
    await assertFails(setDoc(doc(db, path), record('bursar1', { sneaky: 1 })));
  });

  it('is never deleted', async () => {
    await setDoc(doc(as('bursar1'), path), record('bursar1'));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
  });
});
