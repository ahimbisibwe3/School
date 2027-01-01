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

describe('Phase 3.5, student reads need a link (there is no PIN any more)', () => {
  const READ_PATHS = [
    'students/stu1',
    'admission_numbers/ABC_1',
    'student_results/ABC_1',
    'student_discipline/ABC_1',
    'student_placements/ABC_1',
    'student_attendance/ABC_1',
  ];
  const OTHER_PATHS = READ_PATHS.map((p) => p.replace('stu1', 'stu2').replace('ABC_1', 'OTHER_2'));
  // Open to staff, tutors and any student with a live PIN session.
  const SHARED_PATHS = ['subjects/s1', 'content_items/existing1', 'topic_progress/s1'];
  const future = () => Math.floor(Date.now() / 1000) + 3600;
  const past = () => Math.floor(Date.now() / 1000) - 60;
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'students/stu2'), { admissionNumber: 'OTHER/2', name: 'Other', status: 'active' });
      await setDoc(doc(db, 'student_links/lk1'), {
        studentId: 'stu1', admissionNumber: 'ABC/1', admissionKey: 'ABC_1', linkedAt: new Date(),
      });
      await setDoc(doc(db, 'student_links/lk2'), {
        studentId: 'stu2', admissionNumber: 'OTHER/2', admissionKey: 'OTHER_2', linkedAt: new Date(),
      });
      for (const [n, id] of [['ABC_1', 'stu1'], ['OTHER_2', 'stu2']]) {
        await setDoc(doc(db, `admission_numbers/${n}`), { admissionNumber: n, studentId: id });
        await setDoc(doc(db, `student_results/${n}`), { admissionNumber: n, subjects: {} });
        await setDoc(doc(db, `student_discipline/${n}`), { admissionNumber: n, cases: {} });
        await setDoc(doc(db, `student_placements/${n}`), { admissionNumber: n, placements: {} });
        await setDoc(doc(db, `student_attendance/${n}`), { admissionNumber: n, units: {} });
      }
      await setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 40 });
    });
  });
  const get = (db, p) => getDoc(doc(db, p));
  it('a linked student reads their own records', async () => {
    for (const p of READ_PATHS) await assertSucceeds(get(student('lk1'), p));
  });
  it('and nobody else\u2019s', async () => {
    for (const p of OTHER_PATHS) await assertFails(get(student('lk1'), p));
    for (const p of READ_PATHS) await assertFails(get(student('lk2'), p));
  });
  it('a linked account needs no PIN claim: any claim value reads the same', async () => {
    for (const db of [student('lk1', null), student('lk1', 0), student('lk1', past()), student('lk1', 'soon')]) {
      for (const p of [...READ_PATHS.slice(0, 1), ...SHARED_PATHS]) await assertSucceeds(get(db, p));
    }
  });
  it('an account with no link reads nothing', async () => {
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(student('no-link'), p));
  });
  it('a staff or tutor account with a PIN claim but no link gains nothing on student records', async () => {
    for (const uid of ['tutor1', 'director1']) {
      for (const p of READ_PATHS) await assertFails(get(student(uid), p));
    }
  });
  it('a signed-out visitor reads none of them', async () => {
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(anon(), p));
  });
  it('subjects, files and progress open to a linked student', async () => {
    for (const p of SHARED_PATHS) await assertSucceeds(get(student('lk1'), p));
    for (const p of SHARED_PATHS) await assertSucceeds(get(student('lk2'), p));
  });
  it('the Registrar side and Principal level read every student record by key', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      for (const p of [...READ_PATHS, ...OTHER_PATHS, ...SHARED_PATHS]) {
        await assertSucceeds(get(as(uid), p));
      }
    }
  });
});
