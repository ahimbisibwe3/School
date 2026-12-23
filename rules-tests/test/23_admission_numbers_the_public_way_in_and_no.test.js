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

  it('a student record is refused without its number reserved in the same batch', async () => {
    await assertFails(setDoc(doc(r(), 'students/n1'), withPerson('n1', admit())));
    await assertSucceeds(admitStudent(doc(r(), 'students/n1'), withPerson('n1', admit())));
  });

  it('a number already taken cannot be admitted again, and nothing is saved', async () => {
    await assertSucceeds(admitStudent(doc(r(), 'students/n1'), withPerson('n1', admit())));
    await assertFails(admitStudent(doc(r(), 'students/n2'), withPerson('n2', admit())));
    let saved = true;
    await env.withSecurityRulesDisabled(async (ctx) => {
      saved = (await getDoc(doc(ctx.firestore(), 'students/n2'))).exists();
    });
    assert.strictEqual(saved, false);
    // A number from before the index is taken too, once it has been backfilled.
    await assertFails(admitStudent(doc(r(), 'students/n3'),
      withPerson('n3', admit({ admissionNumber: 'ADM-JULY25-DNE-001' }))));
  });

  it('a number with a slash reserves a safe key', async () => {
    await assertSucceeds(admitStudent(doc(r(), 'students/s1'),
      withPerson('s1', admit({ admissionNumber: 'N2026/0012' }))));
    await assertSucceeds(getDoc(doc(r(), 'admission_numbers/N2026_0012')));
  });

  it('the reservation must match its student, and cannot be made alone or by others', async () => {
    // Alone: no student record in the batch.
    await assertFails(setDoc(doc(r(), `admission_numbers/${KEY}`), entry()));
    // Pointing at a record that has another number.
    const db = r();
    const wrong = writeBatch(db);
    wrong.set(doc(db, 'students/n1'), withPerson('n1', admit({ admissionNumber: 'ADM-JULY26-DNE-030' })));
    wrong.set(doc(db, `admission_numbers/${KEY}`), entry());
    await assertFails(wrong.commit());
    // Under a key that is not the number's.
    const odd = writeBatch(db);
    odd.set(doc(db, 'students/n1'), withPerson('n1', admit()));
    odd.set(doc(db, 'admission_numbers/N_OTHER'), entry());
    await assertFails(odd.commit());
    // Extra fields.
    const extra = writeBatch(db);
    extra.set(doc(db, 'students/n1'), withPerson('n1', admit()));
    extra.set(doc(db, `admission_numbers/${KEY}`), entry({ note: 'x' }));
    await assertFails(extra.commit());
    // Assistants may reserve a number while the Registrar's Auto-verify is on
    // (see Phase 5, students); nobody else may.
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      const other = as(uid);
      const b = writeBatch(other);
      b.set(doc(other, 'students/n1'), withPerson('n1', admit()));
      b.set(doc(other, `admission_numbers/${KEY}`), entry());
      await assertFails(b.commit());
    }
  });

  it('a reservation is never changed or deleted', async () => {
    const old = `admission_numbers/${numberKey('ADM-JULY25-DNE-001')}`;
    await assertFails(updateDoc(doc(r(), old), { studentId: 'someone-else' }));
    await assertFails(deleteDoc(doc(r(), old)));
    await assertFails(setDoc(doc(r(), old), { admissionNumber: 'ADM-JULY25-DNE-001', studentId: 'old1' }));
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
