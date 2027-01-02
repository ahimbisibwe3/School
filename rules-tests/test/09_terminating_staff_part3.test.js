'use strict';
const path = require('path');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  writeBatch,
  query,
  where,
  serverTimestamp,
} = require('firebase/firestore');

const {
  env,
  subject,
  statusChange,
  staffTerminate,
  tutorTerminate,
  tutorSelfEnd,
  reinstate,
  as,
  seedTerminated,
  staffReinstate,
} = require('./_helpers');

const staffTutorTerminate = (uid, reason, extra = {}) =>
  tutorTerminate(uid, reason, { updatedAt: serverTimestamp(), updatedBy: uid, ...extra });

describe('who suspends whom', () => {
  it('the Leading Director suspends and reactivates a tutor; another Director does not', async () => {
    await assertFails(updateDoc(doc(as('director2'), 'staff/tutor1'), { status: 'suspended', updatedAt: serverTimestamp(), updatedBy: 'director2' }));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/tutor1'), { status: 'suspended', suspendedRank: 3, updatedAt: serverTimestamp(), updatedBy: 'director1' }));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/tutor2'), { status: 'active', updatedAt: serverTimestamp(), updatedBy: 'director1' }));
  });
});

describe('reinstating and clearing staff', () => {
  beforeEach(seedTerminated);

  it('only the Leading Director reinstates a terminated person', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/gone_bursar'), staffReinstate('director1')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/gone_registrar'), staffReinstate('director1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_bursar'), staffReinstate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/gone_registrar'), staffReinstate('deputy1')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/gone_registrar'), staffReinstate('director2')));
  });

  it('a terminated deputy stays terminated: neither the deputy nor the principal reinstates them', async () => {
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/gone_deputy'), staffReinstate('deputy1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_deputy'), staffReinstate('principal1')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/gone_deputy'), staffReinstate('director1')));
  });

  it('nobody else reinstates, and an active person cannot be "reinstated"', async () => {
    for (const uid of ['registrar1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/gone_bursar'), staffReinstate(uid)));
    }
    await assertFails(updateDoc(doc(as('principal1'), 'staff/bursar1'), staffReinstate('principal1')));
  });

  it('only a terminated record can be cleared, and only by the principal or deputy', async () => {
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'staff/gone_bursar')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'staff/gone_registrar')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff/gone_bursar')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'staff/gone_registrar')));
  });

  it('only the principal clears a terminated deputy; the principal record is never cleared', async () => {
    await assertFails(deleteDoc(doc(as('deputy1'), 'staff/gone_deputy')));
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'staff/gone_deputy')));
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/principal1')));
  });
});
