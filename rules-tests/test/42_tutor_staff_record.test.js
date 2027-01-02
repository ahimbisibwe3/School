'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { env, as } = require('./_helpers');

// Step 5, stage 4c: a tutor who is a staff member is suspended, reactivated,
// signed off after leaving, and cleared on the staff record, the same as the
// old tutors record allowed.
describe('managing a tutor on the staff record', () => {
  const tutor = (status, extra = {}) => ({
    name: 'T', email: 't@example.com', role: 'staffMember', status,
    position: 'Tutor', roles: ['tutor'], createdAt: new Date(), ...extra,
  });
  const stamp = (uid) => ({ updatedAt: serverTimestamp(), updatedBy: uid });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'staff/tut1'), tutor('active'));
      await setDoc(doc(db, 'staff/tut2'), tutor('suspended'));
      await setDoc(doc(db, 'staff/tut3'), tutor('terminated', { terminationReason: 'resigned' }));
      await setDoc(doc(db, 'staff/plain1'), { ...tutor('active'), roles: [], position: 'Nurse' });
    });
  });

  it('the Registrar, an active assistant, Principal and any Director suspend and reactivate a tutor', async () => {
    const ranks = { registrar1: 1, regasst1: 1, principal1: 2, director1: 3 };
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'director1']) {
      await assertSucceeds(updateDoc(doc(as(uid), 'staff/tut1'), { status: 'suspended', suspendedRank: ranks[uid], ...stamp(uid) }));
      // Lifted again, so the next person starts from an active record.
      await assertSucceeds(updateDoc(doc(as(uid), 'staff/tut1'), { status: 'active', ...stamp(uid) }));
      await assertSucceeds(updateDoc(doc(as(uid), 'staff/tut2'), { status: 'active', ...stamp(uid) }));
    }
  });

  it('the Bursar side, custom staff and a suspended assistant do not, and the stamp must be honest', async () => {
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'publisher1', 'regasst2', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/tut1'), { status: 'suspended', ...stamp(uid) }));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut1'), { status: 'suspended', ...stamp('someoneelse') }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut1'), { status: 'suspended', name: 'X', ...stamp('registrar1') }));
    // The Registrar suspends only a tutor, not other custom staff.
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/plain1'), { status: 'suspended', ...stamp('registrar1') }));
  });

  it('the Registrar cannot terminate a tutor', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut1'), {
      status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'registrar1',
      terminationReason: 'misconduct', ...stamp('registrar1'),
    }));
  });

  it('the Registrar side signs off the audit of a departed tutor, and only then', async () => {
    const signOff = (uid) => ({
      auditReviewedAt: serverTimestamp(), auditReviewedBy: uid, auditNote: 'Checked.',
    });
    for (const uid of ['registrar1', 'regasst1']) {
      await assertSucceeds(updateDoc(doc(as(uid), 'staff/tut3'), signOff(uid)));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut1'), signOff('registrar1')));
    for (const uid of ['bursar1', 'askari1', 'regasst2', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/tut3'), signOff(uid)));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut3'), { ...signOff('registrar1'), auditReviewedBy: 'x' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut3'), { ...signOff('registrar1'), auditNote: 'x'.repeat(501) }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/tut3'), { ...signOff('registrar1'), name: 'X' }));
  });

  it('only a terminated tutor is cleared, and only by the Principal level', async () => {
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/tut1')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff/tut3')));
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'staff/tut3')));
  });
});
