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

describe('terminating staff', () => {
  // Executes a proposal with the given approvals, as the Leading Director.
  const terminateByProposal = async (uid, role, approvals) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'director_roster/current'), { uids: ['director1', 'director2'] });
      await setDoc(doc(db, 'staff_terminations/t1'), {
        staffUid: uid, role, reason: 'dismissed', note: '', approvals,
        state: 'open', createdBy: 'director1', createdAt: new Date(),
      });
    });
    const db = as('director1');
    const batch = writeBatch(db);
    batch.update(doc(db, `staff/${uid}`), staffTerminate('director1', 'dismissed', { terminationProposal: 't1' }));
    batch.update(doc(db, 'staff_terminations/t1'), { state: 'executed', closedAt: serverTimestamp() });
    return batch.commit();
  };
  it('only the Leading Director terminates custom staff, with a reason', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/askari1'), staffTerminate('director1', 'resigned', { terminationNote: 'Gross misconduct' })));
  });
  it('the Registrar and the Bursar cannot be terminated by one person, even the Leading Director', async () => {
    await assertFails(updateDoc(doc(as('director1'), 'staff/bursar1'), staffTerminate('director1', 'dismissed')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/registrar2'), staffTerminate('director1', 'leftAndAbsent')));
  });
  it('the Registrar or the Bursar is terminated only once every Director has approved', async () => {
    await assertFails(terminateByProposal('bursar1', 'bursar', ['director1']));
    await assertSucceeds(terminateByProposal('bursar1', 'bursar', ['director1', 'director2']));
    await assertSucceeds(terminateByProposal('registrar2', 'registrar', ['director1', 'director2']));
  });
  it('the Principal, the Deputy and other Directors cannot terminate staff', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/bursar1'), staffTerminate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/askari1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/bursar1'), staffTerminate('director2')));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/regasst1'), staffTerminate('registrar1')));
  });
  it('a termination needs a valid reason, a true stamp and nothing extra', async () => {
    const db = as('director1');
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('director1', 'terminated')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'because')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), { ...staffTerminate('director1'), terminatedBy: 'deputy1' }));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), { ...staffTerminate('director1'), terminatedAt: new Date(Date.now() - 60000) }));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'other', { terminationNote: 'x'.repeat(501) })));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'other', { role: 'registrar' })));
  });
  it('nobody terminates the deputy on their own, the principal included; nobody terminates the principal or themselves', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/deputy1'), staffTerminate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/principal1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/principal1'), staffTerminate('principal1')));
  });
  it('registrars, bursars, custom staff and tutors cannot terminate anyone', async () => {
    for (const uid of ['registrar1', 'bursar1', 'askari1', 'regasst1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/askari1'), staffTerminate(uid)));
    }
  });
  it('a terminated person cannot be moved straight to suspended', async () => {
    await seedTerminated();
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_bursar'), statusChange('principal1', 'suspended')));
  });
  it('a terminated registrar loses every power at once, but can read their own record', async () => {
    await assertSucceeds(terminateByProposal('registrar1', 'registrar', ['director1', 'director2']));
    await assertFails(setDoc(doc(as('registrar1'), 'subjects/late1'), subject));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'staff/registrar1')));
  });
});
