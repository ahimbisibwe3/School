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

describe('Phase 5 academics: Registrar assistants', () => {
  const turn = (on) => setDoc(doc(as('registrar1'), 'settings/autoVerify'),
    { registrar: on, updatedBy: 'registrar1', updatedAt: serverTimestamp() }, { merge: true });
  const subject = (id) => setDoc(doc(as('asst1'), `subjects/${id}`),
    { name: 'Anatomy', programType: 'certificateNursing', year: 1, semester: 1 });
  const calendar = () => setDoc(doc(as('asst1'), 'settings/semester'),
    { startsOn: '2027-01-11', updatedBy: 'asst1', updatedAt: serverTimestamp() });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (c) => {
      await setDoc(doc(c.firestore(), 'staff/asst1'),
        { name: 'Asst', role: 'staffMember', status: 'active', roles: ['registrarAssistant'] });
    });
  });

  it('writes and deletes directly while Auto-verify is on', async () => {
    await assertSucceeds(subject('b3on'));
    await assertSucceeds(calendar());
    await assertSucceeds(deleteDoc(doc(as('asst1'), 'subjects/b3on')));
  });

  it('cannot write while Auto-verify is off', async () => {
    await assertSucceeds(turn(false));
    await assertFails(subject('b3off'));
    await assertFails(calendar());
    await assertSucceeds(getDoc(doc(as('asst1'), 'settings/semester')));
  });
});
