'use strict';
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
  writeBatch,
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  newTimetable,
  ttEdit,
  as,
  anon,
} = require('./_helpers');

// ---------------------------------------------------------------------
// First-run Principal setup. The seed above models a school that already
// has its Principal (system/setup exists); these tests remove the marker
// to model a brand-new, empty school.
// ---------------------------------------------------------------------
describe('first-run Principal setup', () => {
  const principalRecord = (uid) => ({
    name: 'Grace Namuli',
    email: 'grace@example.com',
    role: 'principal',
    status: 'active',
    createdAt: serverTimestamp(),
    createdBy: uid,
  });
  const marker = (uid) => ({ principalUid: uid, createdAt: serverTimestamp() });

  const freshSchool = () =>
    env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'system/setup'));
    });

  const register = (uid, record = principalRecord(uid), mark = marker(uid)) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'system/setup'), mark);
    batch.set(doc(db, 'staff/' + uid), record);
    return batch.commit();
  };

  it('anyone can read the setup marker but nobody can list or list-read system', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'system/setup')));
    await assertFails(getDocs(collection(anon(), 'system')));
    await assertFails(getDoc(doc(anon(), 'system/other')));
  });

  it('nobody can register as the first Principal; a Director sets the school up', async () => {
    await freshSchool();
    await assertFails(register('newprincipal'));
    await assertFails(setDoc(doc(as('newprincipal'), 'staff/newprincipal'), principalRecord('newprincipal')));
  });

  it('the marker cannot be edited or deleted, even by the Principal', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'system/setup'), { principalUid: 'principal1' }));
    await assertFails(deleteDoc(doc(as('principal1'), 'system/setup')));
    await assertFails(setDoc(doc(as('principal1'), 'system/setup'), marker('principal1')));
  });

  it('no tutors record can be made, before or after set-up: a tutor applies as staff', async () => {
    const tutorDoc = { name: 'New Tutor', email: 'nt@example.com', status: 'pending', phone: '0700000000' };
    await freshSchool();
    await assertFails(setDoc(doc(as('newtutor'), 'tutors/newtutor'), tutorDoc));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'system/setup'), { principalUid: 'p', createdAt: new Date() });
    });
    await assertFails(setDoc(doc(as('newtutor'), 'tutors/newtutor'), tutorDoc));
  });
});
