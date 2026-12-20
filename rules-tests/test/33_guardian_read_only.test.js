'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc, getDocs, collection } = require('firebase/firestore');
const { env, anon, student, guardian } = require('./_helpers');

// A guardian signs in with the student's admission number, names and password.
// The Worker gives that session claims; the rules let it READ what the student
// reads and nothing else, and only while the student's account is live.
describe('Guardian sessions are read-only and end with the student account', () => {
  const READ_PATHS = [
    'students/stu1', 'student_numbers/ABC_1', 'student_results/ABC_1',
    'student_discipline/ABC_1', 'student_placements/ABC_1', 'student_attendance/ABC_1',
  ];
  const OTHER_PATHS = ['students/stu2', 'student_numbers/OTHER_2', 'student_results/OTHER_2'];
  const SHARED_PATHS = ['subjects/s1', 'topic_progress/s1', 'settings/studentNumber'];
  const get = (db, p) => getDoc(doc(db, p));
  const guardianOfAbc = () => guardian('g1', 'ABC_1', 'stu1');

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'students/stu1'), { studentNumber: 'ABC/1', name: 'One', status: 'active' });
      await setDoc(doc(db, 'students/stu2'), { studentNumber: 'OTHER/2', name: 'Other', status: 'active' });
      await setDoc(doc(db, 'student_links/lk1'), {
        studentId: 'stu1', studentNumber: 'ABC/1', studentKey: 'ABC_1', linkedAt: new Date(),
      });
      await setDoc(doc(db, 'student_link_owners/ABC_1'), { uid: 'lk1', linkedAt: new Date() });
      for (const [n, id] of [['ABC_1', 'stu1'], ['OTHER_2', 'stu2']]) {
        await setDoc(doc(db, `student_numbers/${n}`), { studentNumber: n, studentId: id });
        await setDoc(doc(db, `student_results/${n}`), { studentNumber: n, subjects: {} });
        await setDoc(doc(db, `student_discipline/${n}`), { studentNumber: n, cases: {} });
        await setDoc(doc(db, `student_placements/${n}`), { studentNumber: n, placements: {} });
        await setDoc(doc(db, `student_attendance/${n}`), { studentNumber: n, units: {} });
      }
      await setDoc(doc(db, 'subjects/s1'), { name: 'Anatomy' });
      await setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 40 });
      await setDoc(doc(db, 'settings/studentNumber'), { formats: [{ pattern: 'N#' }] });
    });
  });

  it('a guardian reads the student\u2019s records and the shared ones', async () => {
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertSucceeds(get(guardianOfAbc(), p));
  });

  it('but not another student\u2019s', async () => {
    for (const p of OTHER_PATHS) await assertFails(get(guardianOfAbc(), p));
  });

  it('a guardian never writes: not the photo, not records, not the link', async () => {
    const db = guardianOfAbc();
    await assertFails(setDoc(doc(db, 'student_profiles/ABC_1'), { updatedAt: new Date(Date.now() - 60000) }));
    await assertFails(setDoc(doc(db, 'student_results/ABC_1'), { subjects: {} }));
    await assertFails(setDoc(doc(db, 'student_links/g1'), { studentKey: 'ABC_1', studentId: 'stu1' }));
    await assertFails(deleteDoc(doc(db, 'student_results/ABC_1')));
  });

  it('a guardian cannot list collections', async () => {
    await assertFails(getDocs(collection(guardianOfAbc(), 'students')));
  });

  it('a reset or block ends the guardian\u2019s access at once', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'student_link_owners/ABC_1'));
    });
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(guardianOfAbc(), p));
  });

  it('a made-up or empty guardian claim reads nothing', async () => {
    for (const db of [guardian('g2', '', ''), guardian('g2', 'NOPE_9', 'x'), anon()]) {
      for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(db, p));
    }
  });

  it('the student still reads their own and a student cannot borrow the claim', async () => {
    for (const p of READ_PATHS) await assertSucceeds(get(student('lk1'), p));
    for (const p of OTHER_PATHS) await assertFails(get(student('lk1'), p));
  });
});
