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
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  reinstate,
  as,
  student,
  seedTerminated,
} = require('./_helpers');

describe('Phase 5, tutors: the Registrar\'s assistants', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const signOff = (uid) => ({
    auditReviewedAt: serverTimestamp(),
    auditReviewedBy: uid,
    auditNote: 'Files checked',
  });

  beforeEach(seedTerminated);

  it('an assistant suspends, reactivates and assigns tutors and signs off an audit while Auto-verify is on', async () => {
    const a = as('regasst1');
    await assertSucceeds(updateDoc(doc(a, 'staff/tutor1'), { status: 'suspended', suspendedRank: 1, updatedAt: serverTimestamp(), updatedBy: 'regasst1' }));
    await assertSucceeds(updateDoc(doc(a, 'staff/tutor2'), { status: 'active', updatedAt: serverTimestamp(), updatedBy: 'regasst1' }));
    await assertSucceeds(setDoc(doc(a, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertSucceeds(updateDoc(doc(a, 'staff/gone_tutor'), signOff('regasst1')));
  });

  it('with the Registrar\'s Auto-verify off, an assistant changes none of it directly', async () => {
    await switches({ registrar: false });
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, 'staff/tutor1'), { status: 'suspended', updatedAt: serverTimestamp(), updatedBy: 'regasst1' }));
    await assertFails(setDoc(doc(a, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertFails(updateDoc(doc(a, 'staff/gone_tutor'), signOff('regasst1')));
    // The Registrar himself is unaffected.
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'staff/tutor1'), { status: 'suspended', suspendedRank: 1, updatedAt: serverTimestamp(), updatedBy: 'registrar1' }));
  });

  it('an assistant still cannot terminate, reinstate, approve or clear a tutor (it can remove assignments)', async () => {
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, 'staff/tutor1'), { status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'regasst1', terminationReason: 'dismissed' }));
    await assertFails(updateDoc(doc(a, 'staff/gone_tutor'), { status: 'active', reinstatedAt: serverTimestamp(), reinstatedBy: 'regasst1' }));
    await assertFails(updateDoc(doc(a, 'staff/tutorP'), { status: 'active' }));
    await assertFails(deleteDoc(doc(a, 'staff/gone_tutor')));
    await assertSucceeds(deleteDoc(doc(a, 'tutor_assignments/tutor1_s1')));
  });

  it('a Bursar assistant gains none of this', async () => {
    const b = as('bursarasst1');
    await assertFails(updateDoc(doc(b, 'staff/tutor1'), { status: 'suspended', updatedAt: serverTimestamp(), updatedBy: 'bursarasst1' }));
    await assertFails(setDoc(doc(b, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertFails(updateDoc(doc(b, 'staff/gone_tutor'), signOff('bursarasst1')));
  });
});
