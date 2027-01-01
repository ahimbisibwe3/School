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
  it('lets the bursar change tuition for a whole class at once', async () => {
    const db = as('bursar1');
    const ids = Array.from({ length: 30 }, (_, i) => `CLS${100 + i}`);
    for (const code of ids) {
      const batch = writeBatch(db);
      batch.set(doc(db, `fee_numbers/${code}`), { admissionNumber: '', ...stamp('bursar1') });
      batch.set(doc(db, `student_fees/${code}_Y1S1`),
        record({ paymentNumber: code, admissionNumber: '' }));
      await assertSucceeds(batch.commit());
    }
    // Each record gets its log entry in the same batch; a batch holds a few
    // students because rules may look at only so many documents.
    for (let i = 0; i < ids.length; i += 4) {
      const bulk = writeBatch(db);
      for (const code of ids.slice(i, i + 4)) {
        bulk.set(doc(db, `student_fees/${code}_Y1S1/tuition_changes/c1`),
          change(1000, 2000));
        bulk.update(doc(db, `student_fees/${code}_Y1S1`),
          { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
      }
      await assertSucceeds(bulk.commit());
    }
  });
});
