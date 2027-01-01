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
  it('the Bursar side looks students up by number only', async () => {
    const lookup = ['students/stu1', 'admission_numbers/ABC_1', 'students/stu2'];
    for (const uid of ['bursar1', 'bursarasst1']) {
      for (const p of lookup) await assertSucceeds(get(as(uid), p));
      for (const p of ['student_results/ABC_1', 'student_discipline/ABC_1',
        'student_placements/ABC_1', 'student_attendance/ABC_1',
        'subjects/s1', 'content_items/existing1', 'topic_progress/s1']) {
        await assertFails(get(as(uid), p));
      }
    }
  });
  it('custom staff read no student record', async () => {
    for (const uid of ['askari1', 'publisher1']) {
      for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(as(uid), p));
    }
  });
  it('active tutors read subjects, files and progress but no student record', async () => {
    for (const p of SHARED_PATHS) await assertSucceeds(get(as('tutor1'), p));
    for (const p of READ_PATHS) await assertFails(get(as('tutor1'), p));
  });
  it('suspended tutors and Directors read neither', async () => {
    for (const uid of ['tutor2', 'director1', 'registrar2', 'regasst2']) {
      for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(as(uid), p));
    }
  });
  it('a student lists nothing and writes nothing', async () => {
    const db = student('lk1');
    for (const c of ['students', 'admission_numbers', 'student_results', 'student_attendance',
      'student_discipline', 'student_placements']) {
      await assertFails(getDocs(collection(db, c)));
    }
    await assertFails(updateDoc(doc(db, 'students/stu1'), { name: 'Changed' }));
    await assertFails(setDoc(doc(db, 'student_results/ABC_1'), { admissionNumber: 'ABC/1', subjects: {}, updatedBy: 'lk1', updatedAt: serverTimestamp() }));
    await assertFails(deleteDoc(doc(db, 'admission_numbers/ABC_1')));
    await assertFails(updateDoc(doc(db, 'student_links/lk1'), { admissionKey: 'OTHER_2' }));
    await assertFails(setDoc(doc(db, 'subjects/new'), subject));
    await assertFails(setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 100 }));
  });
});
