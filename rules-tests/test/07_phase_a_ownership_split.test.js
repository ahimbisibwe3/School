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
  query,
  where,
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  tutorSelfEnd,
  withPerson,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase A: ownership split', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const newStudent = (extra = {}) => ({ admissionNumber: 'N1', name: 'New', status: 'active', intake: 'JULY26', ...extra });
  it('the principal, deputy and registrar (or an assistant, see Phase 5) suspend tutors; nobody else does', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/tutor1'), { status: 'suspended', suspendedRank: 2, ...stamp('principal1') }));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'staff/tutor3'), { status: 'suspended', suspendedRank: 2, ...stamp('deputy1') }));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'staff/tutor2'), { status: 'active', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(as('bursar1'), 'staff/tutor1'), { status: 'suspended', ...stamp('bursar1') }));
    await assertFails(updateDoc(doc(as('bursarasst1'), 'staff/tutor1'), { status: 'suspended', ...stamp('bursarasst1') }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff/tutor1')));
  });
  it('a tutor can still end their own account, with the stamp', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'staff/tutor1'), tutorSelfEnd('tutor1')));
  });
  it('only the registrar (or an assistant, see Phase 5) assigns tutors to subjects', async () => {
    const assignment = { tutorId: 'tutor3', subjectId: 's1' };
    await assertFails(setDoc(doc(as('principal1'), 'tutor_assignments/tutor3_s1'), assignment));
    await assertFails(setDoc(doc(as('deputy1'), 'tutor_assignments/tutor3_s1'), assignment));
    await assertFails(setDoc(doc(as('bursarasst1'), 'tutor_assignments/tutor3_s1'), assignment));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'tutor_assignments/tutor3_s1'), assignment));
    await assertFails(deleteDoc(doc(as('principal1'), 'tutor_assignments/tutor1_s1')));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'tutor_assignments/tutor1_s1')));
  });
  it('only the registrar side creates, edits and deletes subjects; others cannot delete', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), 'subjects/x1'), subject));
      await assertFails(updateDoc(doc(as(uid), 'subjects/s1'), { name: 'Changed' }));
      await assertFails(deleteDoc(doc(as(uid), 'subjects/s1')));
    }
    await assertSucceeds(setDoc(doc(as('regasst1'), 'subjects/x2'), subject));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'subjects/s1'), { name: 'By assistant' }));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'subjects/x1'), subject));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'subjects/s1'), { name: 'Changed' }));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'subjects/s1')));
    // The assistant deletes too (Phase 5, last batch).
    await assertSucceeds(deleteDoc(doc(as('regasst1'), 'subjects/x2')));
  });
  it('only the registrar (or an assistant, see Phase 5) admits students, with a valid status', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1']) {
      await assertFails(admitStudent(doc(as(uid), 'students/new1'), withPerson('new1', newStudent())));
    }
    await assertSucceeds(admitStudent(doc(as('registrar1'), 'students/new1'), withPerson('new1', newStudent())));
    await assertFails(admitStudent(doc(as('registrar1'), 'students/new2'), withPerson('new2', newStudent({ status: 'deleted' }))));
  });
  it('a transfer out needs the UHPAB letter reference; leave needs a reason and a count', async () => {
    const stu = (data) => updateDoc(doc(as('registrar1'), 'students/stu1'), data);
    await assertFails(stu({ status: 'transferredOut' }));
    await assertFails(stu({ status: 'transferredOut', transferLetter: '' }));
    await assertFails(stu({ status: 'transferredOut', transferLetter: 42 }));
    await assertSucceeds(stu({ status: 'transferredOut', transferLetter: 'UHPAB/TR/2027/014' }));
    await assertFails(stu({ status: 'onLeave' }));
    await assertFails(stu({ status: 'onLeave', leaveReason: 'Illness' }));
    await assertFails(stu({ status: 'onLeave', leaveSemesters: 1 }));
    await assertFails(stu({ status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 0 }));
    await assertFails(stu({ status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 1.5 }));
    await assertFails(stu({ status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 9 }));
    await assertSucceeds(stu({ status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 2 }));
    // Coming back clears the details.
    await assertSucceeds(stu({ status: 'active', leaveReason: deleteField(), leaveSemesters: deleteField() }));
  });
  it('only the registrar (or an assistant, see Phase 5 batch 4) can mark a student on leave or transferred out', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/stu1'),
        { status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 1 }));
      await assertFails(updateDoc(doc(as(uid), 'students/stu1'),
        { status: 'transferredOut', transferLetter: 'UHPAB/TR/1' }));
    }
  });
});
