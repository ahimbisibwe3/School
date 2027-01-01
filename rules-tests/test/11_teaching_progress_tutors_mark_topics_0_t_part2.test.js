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
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
} = require('./_helpers');

describe('Discipline inbox: reports wait for the registrar', () => {
  const report = (uid, name, role, extra = {}) => ({
    admissionNumber: 'ABC/1', studentName: 'Stu', date: '2026-12-01', offence: 'Late', action: '',
    reportedBy: uid, reportedByName: name, reportedByRole: role,
    createdAt: serverTimestamp(), state: 'pending', outcome: '',
    decidedBy: null, decidedAt: null, ...extra,
  });
  const send = (uid, name, role, extra = {}, id = 'r1') =>
    setDoc(doc(as(uid), `discipline_reports/${id}`), report(uid, name, role, extra));
  const byTutor = () => send('tutor1', 'T', 'tutor');
  const decide = (uid, state, extra = {}) => ({
    state, outcome: 'Noted', decidedBy: uid, decidedAt: serverTimestamp(), ...extra,
  });
  const verify = (uid) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'discipline_reports/r1'), decide(uid, 'verified'));
    batch.set(doc(db, 'discipline_cases/r1'), {
      admissionNumber: 'ABC/1', date: '2026-12-01', offence: 'Late', action: '', status: 'open',
      visible: true, updatedBy: uid, updatedAt: serverTimestamp(),
    });
    return batch.commit();
  };
  it('staff and tutors report under their own name and role', async () => {
    await assertSucceeds(byTutor());
    await assertSucceeds(send('askari1', 'Askari', 'staffMember', {}, 'r2'));
    await assertSucceeds(send('principal1', 'Principal', 'principal', {}, 'r3'));
    await assertSucceeds(send('bursar1', 'Bursar', 'bursar', {}, 'r4'));
  });
  it('refuses false identities, suspended accounts and self-verified reports', async () => {
    await assertFails(send('tutor1', 'Someone', 'tutor'));
    await assertFails(send('tutor1', 'T', 'principal'));
    await assertFails(send('askari1', 'Askari', 'registrar'));
    await assertFails(send('tutor2', 'S', 'tutor'));
    await assertFails(send('registrar2', 'Suspended', 'registrar'));
    await assertFails(send('tutor1', 'T', 'tutor', { state: 'verified' }));
    await assertFails(send('tutor1', 'T', 'tutor', { reportedBy: 'tutor3' }));
    await assertFails(send('tutor1', 'T', 'tutor', { offence: '' }));
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'discipline_reports/x'),
      report('x', 'X', 'tutor')));
  });
  it('the Principal and the Deputy read and list all reports, but cannot change or delete them', async () => {
    await assertSucceeds(byTutor());
    for (const uid of ['principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'discipline_reports/r1')));
      await assertSucceeds(getDocs(query(collection(as(uid), 'discipline_reports'), where('state', '==', 'pending'))));
      await assertSucceeds(getDocs(collection(as(uid), 'discipline_reports')));
      await assertFails(updateDoc(doc(as(uid), 'discipline_reports/r1'), decide(uid, 'verified')));
      await assertFails(deleteDoc(doc(as(uid), 'discipline_reports/r1')));
    }
    await assertFails(getDocs(collection(as('director1'), 'discipline_reports')));
    await assertFails(getDocs(collection(as('bursar1'), 'discipline_reports')));
  });
  it('the registrar, the Principal level and the reporter read a report; nobody edits their own', async () => {
    await assertSucceeds(byTutor());
    await assertSucceeds(getDoc(doc(as('registrar1'), 'discipline_reports/r1')));
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'discipline_reports'),
      where('reportedBy', '==', 'tutor1'))));
    // A Registrar assistant reads the inbox too (Phase 5, batch 4).
    await assertSucceeds(getDoc(doc(as('regasst1'), 'discipline_reports/r1')));
    for (const uid of ['tutor3', 'askari1', 'bursarasst1', 'bursar1', 'director1']) {
      await assertFails(getDoc(doc(as(uid), 'discipline_reports/r1')));
    }
    await assertFails(updateDoc(doc(as('tutor1'), 'discipline_reports/r1'), { offence: 'Other' }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'discipline_reports/r1')));
  });
  it('a pending report creates no case; verifying creates it, once', async () => {
    await assertSucceeds(byTutor());
    await assertFails(updateDoc(doc(as('registrar1'), 'discipline_reports/r1'),
      decide('registrar1', 'verified')));
    await assertSucceeds(verify('registrar1'));
    await assertSucceeds(getDoc(doc(as('principal1'), 'discipline_cases/r1')));
    await assertFails(updateDoc(doc(as('registrar1'), 'discipline_reports/r1'),
      decide('registrar1', 'ignored')));
  });
});
