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
  deleteField,
  Bytes,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 5, student photos', () => {
  const KEY = 'ABC_1';
  const photo = (size = 10) => Bytes.fromUint8Array(new Uint8Array(size));
  const own = (size) => ({ photo: photo(size), updatedAt: serverTimestamp() });
  const at = (db) => doc(db, `student_profiles/${KEY}`);
  const down = () => ({ photo: deleteField(), removed: true, updatedAt: serverTimestamp() });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'student_links/lk1'), { studentId: 'stu1', admissionNumber: 'ABC/1', admissionKey: KEY, linkedAt: new Date() });
      await setDoc(doc(db, 'student_links/lk2'), { studentId: 'stu2', admissionNumber: 'OTHER/2', admissionKey: 'OTHER_2', linkedAt: new Date() });
    });
  });

  it('only the linked student sets their own photo', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const db of [student('lk2'), as('registrar1'), as('tutor1'), anon()]) {
      await assertFails(setDoc(at(db), own()));
    }
  });

  it('refuses a photo over 200 KB or an extra field', async () => {
    await assertFails(setDoc(at(student('lk1')), own(204801)));
    await assertFails(setDoc(at(student('lk1')), { ...own(), removed: false }));
    await assertSucceeds(setDoc(at(student('lk1')), own(204800)));
  });

  it('is read by the student, Registrar side and Principal level, nobody else', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const db of [student('lk1'), as('registrar1'), as('regasst1'), as('principal1'), as('deputy1')]) {
      await assertSucceeds(getDoc(at(db)));
    }
    for (const db of [student('lk2'), as('tutor1'), as('bursar1'), as('director1'), as('askari1'), anon()]) {
      await assertFails(getDoc(at(db)));
    }
    await assertFails(getDocs(collection(as('registrar1'), 'student_profiles')));
  });

  it('cannot be taken down by anyone but the student', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const uid of ['registrar1', 'regasst1', 'deputy1', 'principal1', 'director1', 'tutor1', 'bursar1']) {
      await assertFails(updateDoc(at(as(uid)), down()));
    }
    await assertSucceeds(setDoc(at(student('lk1')), { updatedAt: serverTimestamp() }));
  });

  it('the official photo is the Registrar\u2019s, with the same size cap', async () => {
    const bio = (uid, size) => setDoc(doc(as(uid), `student_bio/${KEY}`),
      { dateOfBirth: '2005-01-31', officialPhoto: photo(size), updatedBy: uid, updatedAt: serverTimestamp() }, { merge: true });
    await assertSucceeds(bio('registrar1', 10));
    await assertFails(bio('registrar1', 204801));
    await assertFails(bio('bursar1', 11));
    await assertFails(setDoc(doc(student('lk1'), `student_bio/${KEY}`), { officialPhoto: photo() }));
  });
});
