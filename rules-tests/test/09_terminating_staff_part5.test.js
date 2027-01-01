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

describe('a leaving tutor\'s assignments', () => {
  it('the principal cannot end a tutor, so cannot remove their assignments that way', async () => {
    const db = as('principal1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'staff/tutor1'), staffTutorTerminate('principal1'));
    batch.delete(doc(db, 'tutor_assignments/tutor1_s1'));
    await assertFails(batch.commit());
  });

  it('the Leading Director clears the old assignments as a terminated tutor is reinstated', async () => {
    await seedTerminated();
    const db = as('director1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'staff/gone_tutor'), staffReinstate('director1'));
    batch.delete(doc(db, 'tutor_assignments/gone_tutor_s1'));
    await assertSucceeds(batch.commit());
    await assertFails(deleteDoc(doc(as('director1'), 'tutor_assignments/tutor2_s1')));
  });

  it('the principal cannot remove the assignments of a tutor who stays', async () => {
    await assertFails(deleteDoc(doc(as('principal1'), 'tutor_assignments/tutor1_s1')));
    await assertFails(deleteDoc(doc(as('deputy1'), 'tutor_assignments/tutor2_s1')));
  });

  it('the principal clears leftover assignments of a tutor who already left', async () => {
    await seedTerminated();
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'tutor_assignments/gone_tutor_s1')));
  });

  it('the registrar and an assistant can remove any assignment; others cannot', async () => {
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'tutor_assignments/tutor1_s1')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'tutor_assignments/tutor2_s1')));
    await assertSucceeds(deleteDoc(doc(as('regasst1'), 'tutor_assignments/tutor2_s1')));
  });
});
