'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { env, as } = require('./_helpers');

// A terminated course goes to the archive, with why, when and by whom. The
// details must be honest on every path that writes them.
describe('archiving a terminated student', () => {
  const archive = (uid, extra = {}) => ({
    status: 'archived',
    archivedReason: 'Failed the same paper three times.',
    archivedFrom: 'courseTerminated',
    archivedAt: serverTimestamp(),
    archivedBy: uid,
    ...extra,
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'students/arch1'), { admissionNumber: 'ADM-A', name: 'A', status: 'active' });
      await setDoc(doc(db, 'students/arch2'), { admissionNumber: 'ADM-B', name: 'B', status: 'active' });
      await setDoc(doc(db, 'students/gone1'), {
        admissionNumber: 'ADM-G', name: 'G', status: 'archived', archivedFrom: 'courseTerminated',
        archivedReason: 'Terminated by the Registrar.', archivedAt: new Date(), archivedBy: 'registrar1',
      });
    });
  });

  it('the Registrar and an active assistant archive a student with honest details', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'students/arch1'), archive('registrar1')));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'students/arch2'), archive('regasst1')));
  });

  it('the details must name the signed-in person, the server time and a reason', async () => {
    for (const uid of ['registrar1', 'regasst1']) {
      const db = as(uid);
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { archivedBy: 'someone_else' })));
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { archivedAt: new Date('2020-01-01') })));
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { archivedFrom: 'active' })));
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { archivedReason: '' })));
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { archivedReason: 'x'.repeat(501) })));
      await assertFails(updateDoc(doc(db, 'students/arch1'), archive(uid, { status: 'suspended' })));
    }
  });

  it('nobody else archives a student', async () => {
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'tutor1', 'principal1', 'deputy1', 'director1', 'regasst2']) {
      await assertFails(updateDoc(doc(as(uid), 'students/arch1'), archive(uid)));
    }
  });

  it('a later edit of an archived record is not blocked by its old archive details', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'students/gone1'), { setNumber: 3 }));
  });

  it('an archived student is never deleted', async () => {
    await assertFails(deleteDoc(doc(as('registrar1'), 'students/gone1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'students/gone1')));
  });
});
