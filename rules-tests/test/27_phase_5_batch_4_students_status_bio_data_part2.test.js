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
  it('an assistant edits a student\'s bio data only while Auto-verify is on', async () => {
    const a = as('regasst1');
    const edit = { dateOfBirth: '2006-03-14', district: 'Kampala', village: 'Pece', primarySchool: 'P', secondarySchool: 'S', ...stamp('regasst1') };
    await assertSucceeds(setDoc(doc(a, 'student_bio/PN4'), edit));
    await switches({ registrar: false });
    await assertFails(setDoc(doc(a, 'student_bio/PN4'), { ...edit, district: 'Mbale' }));
    for (const uid of ['principal1']) {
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
