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
  it('admission cannot start a student on leave or transferred out without details', async () => {
    await assertFails(admitStudent(doc(as('registrar1'), 'students/new3'), withPerson('new3', newStudent({ status: 'onLeave' }))));
    await assertFails(admitStudent(doc(as('registrar1'), 'students/new4'), withPerson('new4', newStudent({ status: 'transferredOut' }))));
  });
  it('the registrar sets every student status; nobody else can (but an assistant, see Phase 5 batch 4); nobody deletes', async () => {
    const stu = () => doc(as('registrar1'), 'students/stu1');
    const step = async (label, run) => {
      try { await run(); } catch (e) { throw new Error(`${label}: ${e.message}`); }
    };
    for (const status of ['suspended', 'courseTerminated', 'pushedBack', 'retake',
      'archived', 'completedCourse', 'active']) {
      await step(`setting ${status}`, () => assertSucceeds(updateDoc(stu(), { status })));
    }
    // Graduating is only from a completed course.
    await step('active -> graduated must fail', () => assertFails(updateDoc(stu(), { status: 'graduated' })));
    await step('active -> completedCourse', () => assertSucceeds(updateDoc(stu(), { status: 'completedCourse' })));
    await step('completedCourse -> graduated', () => assertSucceeds(updateDoc(stu(), { status: 'graduated' })));
    await assertFails(updateDoc(stu(), { status: 'deleted' }));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/stu1'), { status: 'suspended' }));
    }
    await assertFails(deleteDoc(doc(as('registrar1'), 'students/stu1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'students/stu1')));
  });
  it('a record with the old "terminated" status can still be edited', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await admitStudent(doc(ctx.firestore(), 'students/old1'), { admissionNumber: 'O1', name: 'Old', status: 'terminated' });
    });
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'students/old1'), { name: 'Renamed' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'students/stu1'), { status: 'terminated' }));
  });
  it('student personal info: registrar and bursar sides read and edit the text, principal and deputy only read', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'student_bio/PN12345'), {
        dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
        primarySchool: 'P', secondarySchool: 'S', ...stamp('registrar1'),
      });
    });
    for (const uid of ['registrar1', 'regasst1', 'bursar1', 'bursarasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'student_bio/PN12345')));
    }
    for (const uid of ['askari1', 'tutor1', 'registrar2']) {
      await assertFails(getDoc(doc(as(uid), 'student_bio/PN12345')));
    }
    await assertFails(getDoc(doc(anon(), 'student_bio/PN12345')));
    const edit = (uid) => updateDoc(doc(as(uid), 'student_bio/PN12345'), { district: 'Kampala', ...stamp(uid) });
    await assertSucceeds(edit('registrar1'));
    await assertSucceeds(edit('regasst1'));
    await assertSucceeds(edit('bursar1'));
    for (const uid of ['principal1', 'deputy1']) await assertFails(edit(uid));
  });
  it('only the registrar manages tutors\' content among staff; the principal only views', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'content_items/existing1'), { isArchived: true }));
    await assertFails(deleteDoc(doc(as('deputy1'), 'content_items/existing1')));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'content_items/existing1'), { isArchived: true }));
  });
  it('the registrar side never sees tuition', async () => {
    await assertFails(getDoc(doc(as('registrar1'), 'student_fees/PN12345_Y1S1')));
    await assertFails(getDoc(doc(as('regasst1'), 'student_fees/PN12345_Y1S1')));
    await assertFails(getDoc(doc(as('bursar1'), 'coursework/PN12345')));
  });
});
