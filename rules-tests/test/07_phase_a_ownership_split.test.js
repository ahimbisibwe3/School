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
    await assertSucceeds(updateDoc(doc(as('principal1'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'tutors/tutor3'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'tutors/tutor2'), { status: 'active' }));
    await assertFails(updateDoc(doc(as('bursar1'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('bursarasst1'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'tutors/tutor1')));
  });

  it('a tutor can still end their own account, with the stamp', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'tutors/tutor1'), tutorSelfEnd('tutor1')));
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

describe('Phase N: notices', () => {
  const newNotice = (from, to, kind, extra = {}) => ({
    toUid: to, kind, title: 'Case outcome', body: 'The case was verified.',
    fromUid: from, fromName: 'Sender', createdAt: serverTimestamp(), readAt: null, ...extra,
  });
  const seed = async (id = 'n1', to = 'tutor1') => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `notices/${id}`), {
        toUid: to, kind: 'discipline_outcome', title: 'T', body: 'B',
        fromUid: 'registrar1', fromName: 'Registrar', createdAt: new Date(), readAt: null,
      });
    });
  };

  it('each kind can be sent only by its owners', async () => {
    const send = (uid, kind, to = 'tutor1') =>
      setDoc(doc(as(uid), `notices/x_${uid}_${kind}`), newNotice(uid, to, kind));
    await assertSucceeds(send('registrar1', 'discipline_outcome'));
    await assertSucceeds(send('registrar1', 'verification_result', 'regasst1'));
    await assertSucceeds(send('bursar1', 'verification_result', 'bursarasst1'));
    await assertSucceeds(send('principal1', 'post_removed'));
    await assertSucceeds(send('deputy1', 'post_removed'));

    await assertFails(send('bursar1', 'discipline_outcome'));
    await assertFails(send('principal1', 'discipline_outcome'));
    await assertFails(send('registrar1', 'post_removed'));
    await assertFails(send('bursar1', 'post_removed'));
    await assertFails(send('regasst1', 'verification_result'));
    await assertFails(send('askari1', 'post_removed'));
    await assertFails(send('tutor1', 'discipline_outcome', 'tutor3'));
    await assertFails(send('registrar2', 'discipline_outcome'));
    // Only the Worker sends these, with the service account.
    await assertFails(send('registrar1', 'trash_reminder'));
    await assertFails(send('registrar1', 'trash_cleaned'));
    await assertFails(send('registrar1', 'direct_message'));
    await assertFails(setDoc(doc(anon(), 'notices/anon1'), newNotice('registrar1', 'tutor1', 'discipline_outcome')));
  });

  it('a notice must be well-formed and truthfully signed', async () => {
    const db = as('registrar1');
    const ok = (extra) => newNotice('registrar1', 'tutor1', 'discipline_outcome', extra);
    await assertSucceeds(setDoc(doc(db, 'notices/w1'), ok({})));
    await assertSucceeds(setDoc(doc(db, 'notices/w_sensitive'), ok({ sensitive: true })));
    await assertSucceeds(setDoc(doc(db, 'notices/w2'), ok({ ref: { type: 'discipline_case', id: 'c1' } })));
    await assertFails(setDoc(doc(db, 'notices/w3'), ok({ fromUid: 'principal1' })));
    await assertFails(setDoc(doc(db, 'notices/w4'), ok({ createdAt: new Date(0) })));
    await assertFails(setDoc(doc(db, 'notices/w5'), ok({ readAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(doc(db, 'notices/w6'), ok({ title: '' })));
    await assertFails(setDoc(doc(db, 'notices/w7'), ok({ title: 'x'.repeat(101) })));
    await assertFails(setDoc(doc(db, 'notices/w8'), ok({ body: 'x'.repeat(1001) })));
    await assertFails(setDoc(doc(db, 'notices/w9'), ok({ extra: 1 })));
    await assertFails(setDoc(doc(db, 'notices/w10'), ok({ toUid: 'registrar1' })));
    await assertFails(setDoc(doc(db, 'notices/w11'), ok({ toUid: '' })));
    await assertFails(setDoc(doc(db, 'notices/w12'), ok({ ref: { type: 'a', id: 'b', more: 1 } })));
    await assertFails(setDoc(doc(db, 'notices/w_sensitive_invalid'), ok({ sensitive: 'yes' })));
  });

  it('only the recipient reads a notice', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(as('tutor1'), 'notices/n1')));
    for (const uid of ['tutor3', 'registrar1', 'principal1', 'bursar1', 'askari1']) {
      await assertFails(getDoc(doc(as(uid), 'notices/n1')));
    }
    await assertFails(getDoc(doc(anon(), 'notices/n1')));
  });

  it('a person lists only their own notices', async () => {
    await seed('n1', 'tutor1');
    await seed('n2', 'tutor3');
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'notices'), where('toUid', '==', 'tutor1'))));
    await assertFails(getDocs(query(collection(as('tutor1'), 'notices'), where('toUid', '==', 'tutor3'))));
    await assertFails(getDocs(collection(as('tutor1'), 'notices')));
    await assertFails(getDocs(collection(as('registrar1'), 'notices')));
  });

  it('the recipient can mark read or unread and archive, and change nothing else', async () => {
    await seed();
    const mark = (uid, extra = {}) =>
      updateDoc(doc(as(uid), 'notices/n1'), { readAt: serverTimestamp(), ...extra });
    await assertFails(mark('registrar1'));
    await assertFails(mark('tutor3'));
    await assertFails(mark('tutor1', { body: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { body: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { readAt: new Date(0) }));
    await assertSucceeds(mark('tutor1'));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { readAt: null }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: null }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: new Date(0) }));
    await assertFails(updateDoc(doc(as('registrar1'), 'notices/n1'), { archivedAt: serverTimestamp() }));
  });

  it('only the recipient can delete a notice', async () => {
    await seed();
    for (const uid of ['tutor3', 'registrar1', 'principal1']) {
      await assertFails(deleteDoc(doc(as(uid), 'notices/n1')));
    }
    await assertSucceeds(deleteDoc(doc(as('tutor1'), 'notices/n1')));
  });
});
