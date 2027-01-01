'use strict';
const assert = require('assert');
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
} = require('firebase/firestore');

const {
  env,
  withPerson,
  numberKey,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Admission numbers: the public way in, and no duplicates', () => {
  const r = () => as('registrar1');
  const admit = (extra = {}) => ({
    admissionNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', ...extra,
  });
  const entry = (extra = {}) => ({ admissionNumber: 'ADM-JULY26-DNE-024', studentId: 'n1', ...extra });
  const KEY = numberKey('ADM-JULY26-DNE-024');
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'intakes/JULY26'), { label: 'JULY26', admissionOpen: true, uhpabVerified: false, sets: {} });
      await setDoc(doc(db, 'students/old1'), { personId: 'old1', admissionNumber: 'ADM-JULY25-DNE-001', name: 'Old', status: 'active', intake: 'JULY26' });
      await setDoc(doc(db, `admission_numbers/${numberKey('ADM-JULY25-DNE-001')}`), { admissionNumber: 'ADM-JULY25-DNE-001', studentId: 'old1' });
    });
  });
  it('the number of a terminated or archived student is never given to anyone else', async () => {
    const number = 'ADM-JULY25-DNE-001';
    const reserved = `admission_numbers/${numberKey(number)}`;
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'students/old1'), {
        status: 'archived', archivedReason: 'terminated', archivedFromStatus: 'terminated',
      });
    });
    // Not by a new admission, not by freeing the reservation, not by pointing it elsewhere.
    await assertFails(admitStudent(doc(r(), 'students/n9'),
      withPerson('n9', admit({ admissionNumber: number }))));
    for (const db of [r(), as('principal1')]) {
      await assertFails(deleteDoc(doc(db, reserved)));
      await assertFails(updateDoc(doc(db, reserved), { studentId: 'n9' }));
    }
    await env.withSecurityRulesDisabled(async (ctx) => {
      const entry = await getDoc(doc(ctx.firestore(), reserved));
      assert.strictEqual(entry.data().studentId, 'old1');
    });
  });
  it('an admission number never changes on its record', async () => {
    await assertFails(updateDoc(doc(r(), 'students/old1'), { admissionNumber: 'ADM-JULY25-DNE-999' }));
    await assertSucceeds(updateDoc(doc(r(), 'students/old1'), { status: 'suspended' }));
  });
  it('staff can get a number and a student by ID, but only staff can list', async () => {
    const old = `admission_numbers/${numberKey('ADM-JULY25-DNE-001')}`;
    const found = await assertSucceeds(getDoc(doc(r(), old)));
    assert.strictEqual(found.data().studentId, 'old1');
    await assertSucceeds(getDoc(doc(r(), 'students/old1')));
    // An unknown number is just empty, not an error.
    const none = await assertSucceeds(getDoc(doc(r(), 'admission_numbers/N_NOPE')));
    assert.strictEqual(none.exists(), false);
    // Signed-out visitors and tutors read neither.
    for (const db of [anon(), as('tutor1')]) {
      await assertFails(getDoc(doc(db, old)));
      await assertFails(getDoc(doc(db, 'students/old1')));
    }

    for (const db of [anon(), as('tutor1')]) {
      await assertFails(getDocs(collection(db, 'students')));
      await assertFails(getDocs(collection(db, 'admission_numbers')));
      await assertFails(getDocs(query(collection(db, 'students'), where('admissionNumber', '==', 'ADM-JULY25-DNE-001'))));
    }
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'bursar1', 'regasst1']) {
      await assertSucceeds(getDocs(collection(as(uid), 'students')));
      await assertSucceeds(getDocs(collection(as(uid), 'admission_numbers')));
    }
  });
});
