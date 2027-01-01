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
  it('logs every tuition change, and a change cannot be made in silence', async () => {
    await assertSucceeds(open());
    const db = as('bursar1');
    // No log entry: refused.
    await assertFails(updateDoc(doc(db, feePath), { tuition: 2000, ...stamp('bursar1') }));
    await assertFails(updateDoc(doc(db, feePath),
      { tuition: 2000, lastTuitionChangeId: 'none', ...stamp('bursar1') }));
    // Wrong old amount, wrong new amount, no reason, someone else's name: refused.
    for (const bad of [change(999, 2000), change(1000, 3000), change(1000, 2000, { reason: '' }),
        change(1000, 2000, { reason: 'x'.repeat(201) }), change(1000, 2000, { recordedBy: 'bursar2' }),
        change(1000, 2000, { extra: 1 })]) {
      const batch = writeBatch(db);
      batch.set(doc(db, `${feePath}/tuition_changes/c1`), bad);
      batch.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
      await assertFails(batch.commit());
    }
    // A log entry alone, or a change to the same amount: refused.
    await assertFails(setDoc(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000)));
    const same = writeBatch(db);
    same.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 1000));
    same.update(doc(db, feePath), { tuition: 1000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertFails(same.commit());
    // The right pair works; the log can then never be edited or deleted.
    const ok = writeBatch(db);
    ok.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000));
    ok.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertSucceeds(ok.commit());
    await assertFails(updateDoc(doc(db, `${feePath}/tuition_changes/c1`), { reason: 'edited' }));
    await assertFails(deleteDoc(doc(db, `${feePath}/tuition_changes/c1`)));
    // Money paid cannot ride along with a tuition change.
    await assertFails(updateDoc(doc(db, feePath),
      { tuition: 3000, paid: 5, lastTuitionChangeId: 'c1', ...stamp('bursar1') }));
  });
});
