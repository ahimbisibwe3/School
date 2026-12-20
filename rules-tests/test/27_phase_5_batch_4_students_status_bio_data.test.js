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
  writeBatch,
  query,
  where,
  deleteField,
} = require('firebase/firestore');
const {
  env,
  subject,
  reinstate,
  as,
  student,
  seedTerminated,
} = require('./_helpers');

describe('Phase 5, batch 4: students\' status, bio data and the Discipline inbox for assistants', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const rec = { personId: 'st4', studentNumber: 'ADM-JULY26-CN-044', name: 'Stu', programType: 'certificateNursing', status: 'active', intake: 'JULY26', setNumber: 15 };
  const leaving = (uid, status) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'students/st4'), { status });
    batch.set(doc(db, 'student_movements/st4/events/e1'), {
      kind: 'termination', personId: 'st4', studentName: 'Stu', fromNumber: rec.studentNumber,
      reason: 'Course terminated.', createdBy: uid, createdAt: serverTimestamp(),
    });
    return batch.commit();
  };
  const report = { studentNumber: 'ABC/1', studentName: 'Stu', date: '2026-12-01', offence: 'Late', action: '',
    reportedBy: 'tutor1', reportedByName: 'T', reportedByRole: 'tutor', createdAt: new Date(), state: 'pending',
    outcome: '', decidedBy: null, decidedAt: null };
  const verify = (uid, extra = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'discipline_reports/r1'), { state: 'verified', outcome: 'Noted', decidedBy: uid, decidedAt: serverTimestamp() });
    batch.set(doc(db, 'discipline_cases/r1'), {
      studentNumber: 'ABC/1', date: '2026-12-01', offence: 'Late', action: '', status: 'open',
      visible: true, ...stamp(uid),
    });
    batch.set(doc(db, 'notices/n1'), {
      toUid: 'tutor1', kind: 'discipline_outcome', title: 'Your report was verified', body: 'Noted',
      fromUid: uid, fromName: 'RegAsst', createdAt: serverTimestamp(), readAt: null, ...extra,
    });
    return batch.commit();
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'students/st4'), rec);
      await setDoc(doc(db, 'student_bio/PN4'), { dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece', primarySchool: 'P', secondarySchool: 'S', updatedBy: 'registrar1', updatedAt: new Date() });
      await setDoc(doc(db, 'discipline_reports/r1'), report);
    });
  });

  it('an assistant sets a status, with the details it needs, while Auto-verify is on', async () => {
    const a = as('regasst1');
    await assertSucceeds(updateDoc(doc(a, 'students/st4'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(a, 'students/st4'), { status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 1 }));
    await assertSucceeds(updateDoc(doc(a, 'students/st4'), { status: 'transferredOut', transferLetter: 'UHPAB/22', leaveReason: deleteField(), leaveSemesters: deleteField() }));
    await assertSucceeds(updateDoc(doc(a, 'students/st4'), { status: 'active', transferLetter: deleteField() }));
    // The details are still required, and nothing else may change with it.
    await assertFails(updateDoc(doc(a, 'students/st4'), { status: 'onLeave' }));
    await assertFails(updateDoc(doc(a, 'students/st4'), { status: 'transferredOut' }));
    await assertFails(updateDoc(doc(a, 'students/st4'), { status: 'nonsense' }));
    await assertFails(updateDoc(doc(a, 'students/st4'), { status: 'suspended', name: 'Other' }));
    await assertFails(updateDoc(doc(a, 'students/st4'), { status: 'suspended', setNumber: 16 }));
    await assertFails(updateDoc(doc(a, 'students/st4'), { name: 'Other' }));
  });

  it('a termination with its history line is one batch an assistant may write', async () => {
    await assertSucceeds(leaving('regasst1', 'courseTerminated'));
  });

  it('with the Registrar\'s Auto-verify off, an assistant sets no status and the Registrar still does', async () => {
    await switches({ registrar: false });
    await assertFails(updateDoc(doc(as('regasst1'), 'students/st4'), { status: 'suspended' }));
    await assertFails(leaving('regasst1', 'courseTerminated'));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'students/st4'), { status: 'suspended' }));
  });

  it('nobody else sets a student\'s status', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'bursarasst1', 'askari1', 'director1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/st4'), { status: 'suspended' }));
    }
  });

  it('an assistant edits a student\'s bio data only while Auto-verify is on', async () => {
    const a = as('regasst1');
    const edit = { dateOfBirth: '2006-03-14', district: 'Kampala', village: 'Pece', primarySchool: 'P', secondarySchool: 'S', ...stamp('regasst1') };
    await assertSucceeds(setDoc(doc(a, 'student_bio/PN4'), edit));
    await switches({ registrar: false });
    await assertFails(setDoc(doc(a, 'student_bio/PN4'), { ...edit, district: 'Mbale' }));
    for (const uid of ['principal1', 'bursar1', 'bursarasst1']) {
      await assertFails(setDoc(doc(as(uid), 'student_bio/PN4'), { ...edit, updatedBy: uid }));
    }
  });

  it('an assistant reads the inbox and verifies a report, with its case and notice, while Auto-verify is on', async () => {
    const a = as('regasst1');
    await assertSucceeds(getDocs(query(collection(a, 'discipline_reports'), where('state', '==', 'pending'))));
    await assertSucceeds(verify('regasst1'));
    await assertSucceeds(getDoc(doc(as('principal1'), 'discipline_cases/r1')));
  });

  it('an assistant cannot ignore a report, and verifies nothing while Auto-verify is off', async () => {
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, 'discipline_reports/r1'), { state: 'ignored', outcome: 'No', decidedBy: 'regasst1', decidedAt: serverTimestamp() }));
    await switches({ registrar: false });
    await assertFails(verify('regasst1'));
    await assertSucceeds(verify('registrar1', { fromName: 'Registrar' }));
  });

  it('a Bursar assistant gains none of this', async () => {
    await assertFails(getDoc(doc(as('bursarasst1'), 'discipline_reports/r1')));
    await assertFails(verify('bursarasst1'));
    await assertFails(updateDoc(doc(as('bursarasst1'), 'students/st4'), { status: 'suspended' }));
  });
});

describe('Phase 5, tutors: the Registrar\'s assistants', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const signOff = (uid) => ({
    auditReviewedAt: serverTimestamp(),
    auditReviewedBy: uid,
    auditNote: 'Files checked',
  });

  beforeEach(seedTerminated);

  it('an assistant suspends, reactivates and assigns tutors and signs off an audit while Auto-verify is on', async () => {
    const a = as('regasst1');
    await assertSucceeds(updateDoc(doc(a, 'tutors/tutor1'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(a, 'tutors/tutor2'), { status: 'active' }));
    await assertSucceeds(setDoc(doc(a, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertSucceeds(updateDoc(doc(a, 'tutors/gone_tutor'), signOff('regasst1')));
  });

  it('with the Registrar\'s Auto-verify off, an assistant changes none of it directly', async () => {
    await switches({ registrar: false });
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(setDoc(doc(a, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertFails(updateDoc(doc(a, 'tutors/gone_tutor'), signOff('regasst1')));
    // The Registrar himself is unaffected.
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'tutors/tutor1'), { status: 'suspended' }));
  });

  it('an assistant still cannot terminate, reinstate, approve or clear a tutor (it can remove assignments)', async () => {
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, 'tutors/tutor1'), { status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'regasst1', terminationReason: 'dismissed' }));
    await assertFails(updateDoc(doc(a, 'tutors/gone_tutor'), { status: 'active', reinstatedAt: serverTimestamp(), reinstatedBy: 'regasst1' }));
    await assertFails(updateDoc(doc(a, 'tutors/tutorP'), { status: 'active' }));
    await assertFails(deleteDoc(doc(a, 'tutors/gone_tutor')));
    await assertSucceeds(deleteDoc(doc(a, 'tutor_assignments/tutor1_s1')));
  });

  it('a Bursar assistant gains none of this', async () => {
    const b = as('bursarasst1');
    await assertFails(updateDoc(doc(b, 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(setDoc(doc(b, 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' }));
    await assertFails(updateDoc(doc(b, 'tutors/gone_tutor'), signOff('bursarasst1')));
  });
});

describe('Phase 5 academics: Registrar assistants', () => {
  const turn = (on) => setDoc(doc(as('registrar1'), 'settings/autoVerify'),
    { registrar: on, updatedBy: 'registrar1', updatedAt: serverTimestamp() }, { merge: true });
  const subject = (id) => setDoc(doc(as('asst1'), `subjects/${id}`),
    { name: 'Anatomy', programType: 'certificateNursing', year: 1, semester: 1 });
  const calendar = () => setDoc(doc(as('asst1'), 'settings/semester'),
    { startsOn: '2027-01-11', updatedBy: 'asst1', updatedAt: serverTimestamp() });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (c) => {
      await setDoc(doc(c.firestore(), 'staff/asst1'),
        { name: 'Asst', role: 'staffMember', status: 'active', roles: ['registrarAssistant'] });
    });
  });

  it('writes and deletes directly while Auto-verify is on', async () => {
    await assertSucceeds(subject('b3on'));
    await assertSucceeds(calendar());
    await assertSucceeds(deleteDoc(doc(as('asst1'), 'subjects/b3on')));
  });

  it('cannot write while Auto-verify is off', async () => {
    await assertSucceeds(turn(false));
    await assertFails(subject('b3off'));
    await assertFails(calendar());
    await assertSucceeds(getDoc(doc(as('asst1'), 'settings/semester')));
  });
});
