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
  serverTimestamp,
  writeBatch,
  query,
  where,
  Timestamp,
} = require('firebase/firestore');

const {
  env,
  newPost,
  as,
  anon,
  student,
} = require('./_helpers');

describe('student fees', () => {
  const id = 'PN12345_Y1S1';
  const feePath = `student_fees/${id}`;
  const as = (uid) => env.authenticatedContext(uid).firestore();
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const record = (extra = {}) => ({
    paymentNumber: 'PN12345', admissionNumber: 'JAN26/U028/MCK/001', name: 'Mary Achieng',
    programType: 'certificateNursing', year: 1, semester: 1,
    tuition: 1000, paid: 0, ...stamp('bursar1'), ...extra,
  });
  const open = (extra = {}, owner = 'JAN26/U028/MCK/001') => {
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, 'fee_numbers/PN12345'), { admissionNumber: owner, ...stamp('bursar1') });
    batch.set(doc(db, feePath), record(extra));
    return batch.commit();
  };
  const pay = (amount, paid, { pid = 'p1', method = 'bank' } = {}) => {
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, `${feePath}/payments/${pid}`), {
      amount, method, reference: 'R1', paidAt: serverTimestamp(), recordedBy: 'bursar1', createdAt: serverTimestamp(),
    });
    batch.update(doc(db, feePath), { paid, lastPaymentId: pid, ...stamp('bursar1') });
    return batch.commit();
  };
  const change = (from, to, extra = {}) => ({
    from, to, reason: 'Fee review', recordedBy: 'bursar1', createdAt: serverTimestamp(), ...extra,
  });
  it('the tuition log is read by the bursar side and principal level only', async () => {
    await assertSucceeds(open());
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000));
    batch.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertSucceeds(batch.commit());
    await assertSucceeds(getDocs(collection(as('principal1'), `${feePath}/tuition_changes`)));
    for (const uid of ['registrar1', 'tutor1', 'askari1']) {
      await assertFails(getDocs(collection(as(uid), `${feePath}/tuition_changes`)));
    }
    await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(),
      `${feePath}/tuition_changes`)));
    for (const uid of ['principal1', 'registrar1', 'tutor1']) {
      const own = as(uid);
      const other = writeBatch(own);
      other.set(doc(own, `${feePath}/tuition_changes/c2`), change(2000, 3000, { recordedBy: uid }));
      other.update(doc(own, feePath), { tuition: 3000, lastTuitionChangeId: 'c2', ...stamp(uid) });
      await assertFails(other.commit());
    }
  });
  it('accepts admission numbers in any well-formed shape', async () => {
    await assertSucceeds(open({ admissionNumber: '26-0042' }, '26-0042'));
  });
  it('never deletes', async () => {
    await assertSucceeds(open());
    await assertSucceeds(pay(400, 400));
    await assertFails(deleteDoc(doc(as('bursar1'), feePath)));
    await assertFails(deleteDoc(doc(as('bursar1'), `${feePath}/payments/p1`)));
  });
});
