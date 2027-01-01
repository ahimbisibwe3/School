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
  const rec = { personId: 'st4', admissionNumber: 'ADM-JULY26-CN-044', name: 'Stu', programType: 'certificateNursing', status: 'active', intake: 'JULY26', setNumber: 15 };
  const leaving = (uid, status) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'students/st4'), { status });
    batch.set(doc(db, 'student_movements/st4/events/e1'), {
      kind: 'termination', personId: 'st4', studentName: 'Stu', fromNumber: rec.admissionNumber,
      reason: 'Course terminated.', createdBy: uid, createdAt: serverTimestamp(),
    });
    return batch.commit();
  };
  const report = { admissionNumber: 'ABC/1', studentName: 'Stu', date: '2026-12-01', offence: 'Late', action: '',
    reportedBy: 'tutor1', reportedByName: 'T', reportedByRole: 'tutor', createdAt: new Date(), state: 'pending',
    outcome: '', decidedBy: null, decidedAt: null };
  const verify = (uid, extra = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'discipline_reports/r1'), { state: 'verified', outcome: 'Noted', decidedBy: uid, decidedAt: serverTimestamp() });
    batch.set(doc(db, 'discipline_cases/r1'), {
      admissionNumber: 'ABC/1', date: '2026-12-01', offence: 'Late', action: '', status: 'open',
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
});
