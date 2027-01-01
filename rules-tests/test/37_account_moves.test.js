'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');
const { as, anon } = require('./_helpers');

describe('account moves', () => {
  const path = 'account_moves/m1';

  it('the Registrar and the Principal level read them; nobody writes them', async () => {
    for (const uid of ['registrar1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), path)));
    }
    for (const db of [anon(), as('bursar1'), as('tutor1')]) {
      await assertFails(getDoc(doc(db, path)));
    }
    for (const uid of ['registrar1', 'principal1']) {
      await assertFails(setDoc(doc(as(uid), path), { fromNumber: 'A', toNumber: 'B' }));
      await assertFails(deleteDoc(doc(as(uid), path)));
    }
  });
});
