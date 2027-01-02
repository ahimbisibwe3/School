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

describe('terminating, reinstating and clearing tutors', () => {
  it('the registrar suspends and reactivates a tutor but cannot terminate, reinstate or clear', async () => {
    await seedTerminated();
    const db = as('registrar1');
    await assertSucceeds(updateDoc(doc(db, 'staff/tutor1'), { status: 'suspended', suspendedRank: 1, updatedAt: serverTimestamp(), updatedBy: 'registrar1' }));
    await assertSucceeds(updateDoc(doc(db, 'staff/tutor2'), { status: 'active', updatedAt: serverTimestamp(), updatedBy: 'registrar1' }));
    await assertFails(updateDoc(doc(db, 'staff/tutor3'), staffTutorTerminate('registrar1')));
    await assertFails(updateDoc(doc(db, 'staff/tutor2'), staffTutorTerminate('registrar1')));
    await assertFails(updateDoc(doc(db, 'staff/gone_tutor'), staffReinstate('registrar1')));
    await assertFails(deleteDoc(doc(db, 'staff/gone_tutor')));
  });

  it('only the Leading Director terminates an active or suspended tutor, with a reason', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/tutor1'), staffTutorTerminate('director1', 'dismissed')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/tutor2'), staffTutorTerminate('director1', 'leftAndAbsent', { terminationNote: 'Went home' })));
    await assertFails(updateDoc(doc(as('director1'), 'staff/tutor3'), { status: 'terminated' }));
    await assertFails(updateDoc(doc(as('director1'), 'staff/tutor3'), staffTutorTerminate('director1', 'nope')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/tutor3'), { ...staffTutorTerminate('director1'), name: 'Renamed' }));
  });

  it('the Principal, the Deputy and other Directors cannot terminate a tutor', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/tutor1'), staffTutorTerminate('principal1', 'dismissed')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/tutor2'), staffTutorTerminate('deputy1', 'dismissed')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/tutor3'), staffTutorTerminate('director2', 'dismissed')));
  });

  it('a tutor ends only their own account, as a resignation with the stamp', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'staff/tutor1'), tutorSelfEnd('tutor1')));
    await assertFails(updateDoc(doc(as('tutor3'), 'staff/tutor3'), { status: 'terminated' }));
    await assertFails(updateDoc(doc(as('tutor3'), 'staff/tutor3'), tutorTerminate('tutor3', 'dismissed')));
    await assertFails(updateDoc(doc(as('tutor3'), 'staff/tutor1'), tutorSelfEnd('tutor3')));
    await assertFails(updateDoc(doc(as('tutor2'), 'staff/tutor2'), tutorSelfEnd('tutor2')));
  });

  it('only the Leading Director reinstates a terminated tutor; the tutor cannot do it themselves', async () => {
    await seedTerminated();
    await assertFails(updateDoc(doc(as('gone_tutor'), 'staff/gone_tutor'), staffReinstate('gone_tutor')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_tutor'), staffReinstate('principal1')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/gone_tutor'), staffReinstate('director2')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/gone_tutor'), staffReinstate('director1')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/tutor1'), staffReinstate('director1')));
  });

  it('only a terminated tutor can be cleared, and only by the principal or deputy', async () => {
    await seedTerminated();
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/tutor1')));
    await assertFails(deleteDoc(doc(as('gone_tutor'), 'staff/gone_tutor')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'staff/gone_tutor')));
  });

  it('a terminated tutor cannot upload even when an assignment is left over', async () => {
    await seedTerminated();
    const item = { subjectId: 's1', category: 'Notes', fileName: 'n.pdf', fileUrl: 'https://example.com/n.pdf', storagePath: 'subjects/s1/content/n.pdf', isArchived: false, uploadedByTutorId: 'gone_tutor' };
    await assertFails(setDoc(doc(as('gone_tutor'), 'content_items/late1'), item));
  });
});
