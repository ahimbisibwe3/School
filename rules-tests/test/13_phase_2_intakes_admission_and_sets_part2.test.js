'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

const {
  withPerson,
  admitStudent,
  as,
} = require('./_helpers');

describe('Phase 2: intakes, admission and sets', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const newIntake = (extra = {}) => ({
    label: 'JAN27', admissionOpen: true, uhpabVerified: false, sets: {},
    createdBy: 'registrar1', createdAt: serverTimestamp(), ...extra,
  });
  const admit = (extra = {}) => ({
    admissionNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', setNumber: 15, ...extra,
  });
  it('the secretary types the set and HTIN only; others cannot', async () => {
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 16 }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'students/stu1'), { htin: 'N2026/0012' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 'x' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { name: 'Other' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 17, status: 'suspended', name: 'Other' }));
    await assertFails(updateDoc(doc(as('regasst2'), 'students/stu1'), { setNumber: 16 }));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/stu1'), { setNumber: 16 }));
    }
  });
});
