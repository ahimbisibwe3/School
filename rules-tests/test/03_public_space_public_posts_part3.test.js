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
  it('the bursar can open a record', async () => {
    await assertSucceeds(open());
  });
  it('rejects a wrong id, money already paid, or extra fields', async () => {
    await assertFails(open({ paymentNumber: 'OTHER1' }));
    await assertFails(open({ paid: 5 }));
    await assertFails(open({ note: 'x' }));
    await assertFails(open({}, 'JAN26/U028/MCK/002'));
    await assertFails(setDoc(doc(as('bursar1'), feePath), record()));
  });
  it('only the bursar writes; only bursar and principal level read', async () => {
    await assertSucceeds(open());
    for (const uid of ['principal1', 'deputy1', 'registrar1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), feePath), { tuition: 1, ...stamp(uid) }));
    }
    await assertSucceeds(getDoc(doc(as('principal1'), feePath)));
    await assertSucceeds(getDocs(collection(as('bursar1'), 'student_fees')));
    for (const uid of ['registrar1', 'askari1']) {
      await assertFails(getDocs(collection(as(uid), 'student_fees')));
    }
    await assertFails(getDocs(collection(as('tutor1'), 'student_fees')));
  });
  it('keeps fee data from anyone signed out', async () => {
    await assertSucceeds(open());
    await assertSucceeds(pay(400, 400));
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, feePath)));
    await assertFails(getDocs(collection(db, `${feePath}/payments`)));
    await assertFails(getDoc(doc(db, 'fee_numbers/PN12345')));
  });
  it('only the registrar and bursar sides record bio', async () => {
    const bio = (uid) => setDoc(doc(as(uid), 'student_bio/PN12345'),
      { dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
        primarySchool: 'P', secondarySchool: 'S', ...stamp(uid) });
    await assertSucceeds(bio('registrar1'));
    await assertSucceeds(bio('bursar1'));
    await assertFails(bio('principal1'));
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'student_bio/PN12345')));
    await assertFails(getDoc(doc(db, 'fee_attempts/PN12345_2026-01-01')));
  });
});
