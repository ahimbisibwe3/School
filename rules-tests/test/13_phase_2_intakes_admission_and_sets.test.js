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
    studentNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', setNumber: 15, ...extra,
  });

  it('only the Registrar (or an assistant, see below) opens an intake, and its ID is its label', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1']) {
      await assertFails(setDoc(doc(as(uid), 'intakes/JAN27'), newIntake()));
    }
    await assertSucceeds(setDoc(doc(as('registrar1'), 'intakes/JAN27'), newIntake()));
    await assertFails(setDoc(doc(as('registrar1'), 'intakes/OTHER'), newIntake()));
    await assertFails(setDoc(doc(as('registrar1'), 'intakes/jan27'), newIntake({ label: 'jan27' })));
    await assertFails(setDoc(doc(as('registrar1'), 'intakes/JAN28'),
      newIntake({ label: 'JAN28', admissionOpen: false })));
    await assertFails(setDoc(doc(as('registrar1'), 'intakes/JAN29'),
      newIntake({ label: 'JAN29', uhpabVerified: true })));
  });

  it('the Registrar and assistants read intakes; others do not', async () => {
    for (const uid of ['registrar1', 'regasst1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'intakes/JULY26')));
    }
    for (const uid of ['principal1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(getDoc(doc(as(uid), 'intakes/JULY26')));
    }
  });

  it('the Registrar closes and reopens admission; the rest of the staff do not', async () => {
    const r = as('registrar1');
    await assertSucceeds(updateDoc(doc(r, 'intakes/JULY26'), { admissionOpen: false, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, 'intakes/JAN26'), { admissionOpen: true, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(as('principal1'), 'intakes/JULY26'), { admissionOpen: false, ...stamp('principal1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { label: 'RENAMED', ...stamp('registrar1') }));
    await assertFails(deleteDoc(doc(r, 'intakes/JULY26')));
  });

  it('a verified intake stays closed; verifying closes it', async () => {
    const r = as('registrar1');
    await assertFails(updateDoc(doc(r, 'intakes/JULY25'), { admissionOpen: true, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY25'), { uhpabVerified: false, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { uhpabVerified: true, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, 'intakes/JULY26'),
      { uhpabVerified: true, admissionOpen: false, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { admissionOpen: true, ...stamp('registrar1') }));
  });

  it('the Registrar types the set per series; numbers only, in range', async () => {
    const r = as('registrar1');
    await assertSucceeds(updateDoc(doc(r, 'intakes/JULY26'),
      { sets: { certificate: 15, diplomaDirect: 7, diplomaExtension: 3 }, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { sets: { certificate: 'x' }, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { sets: { certificate: 0 }, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, 'intakes/JULY26'), { sets: { other: 1 }, ...stamp('registrar1') }));
  });

  it('admission needs an open intake that exists', async () => {
    const r = as('registrar1');
    await assertSucceeds(admitStudent(doc(r, 'students/a1'), withPerson('a1', admit())));
    await assertFails(admitStudent(doc(r, 'students/a2'), withPerson('a2', admit({ intake: 'JAN26' }))));
    await assertFails(admitStudent(doc(r, 'students/a3'), withPerson('a3', admit({ intake: 'JULY25' }))));
    await assertFails(admitStudent(doc(r, 'students/a4'), withPerson('a4', admit({ intake: 'NOPE26' }))));
    const noIntake = admit();
    delete noIntake.intake;
    await assertFails(admitStudent(doc(r, 'students/a5'), noIntake));
  });

  it('closing an intake stops further admission to it', async () => {
    const r = as('registrar1');
    await assertSucceeds(admitStudent(doc(r, 'students/b1'), withPerson('b1', admit())));
    await updateDoc(doc(r, 'intakes/JULY26'), { admissionOpen: false, ...stamp('registrar1') });
    await assertFails(admitStudent(doc(r, 'students/b2'), withPerson('b2', admit({ studentNumber: 'ADM-JULY26-DNE-025' }))));
    await updateDoc(doc(r, 'intakes/JULY26'), { admissionOpen: true, ...stamp('registrar1') });
    await assertSucceeds(admitStudent(doc(r, 'students/b2'), withPerson('b2', admit({ studentNumber: 'ADM-JULY26-DNE-025' }))));
  });

  it('the set and the UHPAB NSIN are validated', async () => {
    const r = as('registrar1');
    await assertSucceeds(admitStudent(doc(r, 'students/c1'), withPerson('c1', admit({ setNumber: 15.5 }))));
    await assertFails(admitStudent(doc(r, 'students/c2'), withPerson('c2', admit({ setNumber: 'fifteen' }))));
    await assertFails(admitStudent(doc(r, 'students/c3'), withPerson('c3', admit({ setNumber: 0 }))));
    await assertFails(admitStudent(doc(r, 'students/c4'), withPerson('c4', admit({ uhpabNsin: 7 }))));
    await assertSucceeds(updateDoc(doc(r, 'students/stu1'), { uhpabNsin: 'N2026/0012' }));
  });

  it('the secretary types the set and NSIN only; others cannot', async () => {
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 16 }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'students/stu1'), { uhpabNsin: 'N2026/0012' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 'x' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { name: 'Other' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/stu1'), { setNumber: 17, status: 'suspended', name: 'Other' }));
    await assertFails(updateDoc(doc(as('regasst2'), 'students/stu1'), { setNumber: 16 }));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/stu1'), { setNumber: 16 }));
    }
  });
});
