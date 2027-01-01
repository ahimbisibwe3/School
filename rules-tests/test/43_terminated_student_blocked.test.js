'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc } = require('firebase/firestore');
const { env, student, guardian } = require('./_helpers');

// A student whose course was terminated (or who is archived and not moved to a
// new number) is blocked completely: the student's account and any guardian
// read nothing, not even their own record. A student moved to a new number is
// archived on the old record, and is not blocked by that.
describe('A terminated student and their guardian are blocked completely', () => {
  const get = (db, p) => getDoc(doc(db, p));
  const OWN = ['students/stu1', 'admission_numbers/ABC_1', 'student_results/ABC_1', 'subjects/s1'];

  const setStatus = (data) => env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'students/stu1'),
      { admissionNumber: 'ABC/1', name: 'One', ...data });
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'student_links/lk1'), {
        studentId: 'stu1', admissionNumber: 'ABC/1', admissionKey: 'ABC_1', linkedAt: new Date(),
      });
      await setDoc(doc(db, 'student_link_owners/ABC_1'), { uid: 'lk1', linkedAt: new Date() });
      await setDoc(doc(db, 'admission_numbers/ABC_1'), { admissionNumber: 'ABC_1', studentId: 'stu1' });
      await setDoc(doc(db, 'student_results/ABC_1'), { admissionNumber: 'ABC_1', subjects: {} });
      await setDoc(doc(db, 'subjects/s1'), { name: 'Anatomy' });
    });
  });

  it('a live student reads their own records', async () => {
    await setStatus({ status: 'active' });
    for (const p of OWN) await assertSucceeds(get(student('lk1'), p));
    for (const p of OWN) await assertSucceeds(get(guardian('g1', 'ABC_1', 'stu1'), p));
  });

  it('a student whose course was terminated reads nothing', async () => {
    await setStatus({ status: 'courseTerminated' });
    for (const p of OWN) await assertFails(get(student('lk1'), p));
  });

  it('an archived student who was not moved reads nothing, nor does a guardian', async () => {
    await setStatus({ status: 'archived', archivedReason: 'Terminated' });
    for (const p of OWN) await assertFails(get(student('lk1'), p));
    for (const p of OWN) await assertFails(get(guardian('g1', 'ABC_1', 'stu1'), p));
  });

  it('a student archived because they moved to a new number is not blocked by that', async () => {
    await setStatus({ status: 'archived', movedTo: 'ABC/2', movedToId: 'stu2' });
    for (const p of OWN) await assertSucceeds(get(student('lk1'), p));
  });

  it('a link whose student record is missing is not treated as terminated', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const { deleteDoc } = require('firebase/firestore');
      await deleteDoc(doc(ctx.firestore(), 'students/stu1'));
    });
    await assertSucceeds(get(student('lk1'), 'subjects/s1'));
  });
});
