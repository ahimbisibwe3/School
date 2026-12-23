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

describe('Teaching progress: tutors mark topics 0 to 100', () => {
  const topics = ['Anatomy', 'Bones / Joints'];
  const divide = () => env.withSecurityRulesDisabled((ctx) =>
    updateDoc(doc(ctx.firestore(), 'subjects/s1'), { topics }));
  const assign = (tutorId, list) => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `tutor_assignments/${tutorId}_s1`),
      { tutorId, subjectId: 's1', topics: list }));
  const mark = (uid, id, percent, extra = {}) =>
    setDoc(doc(as(uid), `topic_progress/${id}`), {
      subjectId: 's1', percent, updatedBy: uid,
      updatedAt: serverTimestamp(), ...extra,
    });

  it('an assigned tutor marks an undivided subject and can change it', async () => {
    await assertSucceeds(mark('tutor1', 's1', 40));
    await assertSucceeds(mark('tutor1', 's1', 100));
    await assertSucceeds(mark('tutor1', 's1', 0));
  });

  it('only 0 to 100 as a whole number', async () => {
    for (const bad of [-1, 101, 50.5, '50']) {
      await assertFails(mark('tutor1', 's1', bad));
    }
  });

  it('others cannot mark progress', async () => {
    for (const uid of ['tutor2', 'tutor3', 'registrar1', 'principal1', 'askari1']) {
      await assertFails(mark(uid, 's1', 10));
    }
    await assertFails(mark('tutor1', 's1', 10, { updatedBy: 'tutor3' }));
    await assertFails(mark('tutor1', 's1', 10, { note: 'x' }));
    await assertFails(mark('tutor1', 'other', 10));
  });

  it('a tutor marks only the topics they cover', async () => {
    await divide();
    await assign('tutor1', ['Anatomy']);
    await assign('tutor3', ['Bones / Joints']);
    await assertSucceeds(mark('tutor1', 's1__Anatomy', 30, { topic: 'Anatomy' }));
    await assertSucceeds(mark('tutor3', 's1__Bones %2F Joints', 60, { topic: 'Bones / Joints' }));
    await assertFails(mark('tutor3', 's1__Anatomy', 90, { topic: 'Anatomy' }));
    await assertFails(mark('tutor1', 's1', 90));
  });

  it('the record must match a listed topic', async () => {
    await divide();
    await assertFails(mark('tutor1', 's1', 10));
    await assertFails(mark('tutor1', 's1__Biology', 10, { topic: 'Biology' }));
    await assertFails(mark('tutor1', 's1__wrong', 10, { topic: 'Anatomy' }));
  });

  it('staff and tutors read progress, signed-out visitors do not, nobody deletes it', async () => {
    await assertSucceeds(mark('tutor1', 's1', 20));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'topic_progress/s1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'topic_progress/s1')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'topic_progress/s1')));
    await assertFails(deleteDoc(doc(as('tutor1'), 'topic_progress/s1')));
  });
});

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

  it('only the registrar ignores (an assistant may verify, see Phase 5 batch 4), and a message is required', async () => {
    await assertSucceeds(byTutor());
    for (const uid of ['principal1', 'regasst1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'discipline_reports/r1'), decide(uid, 'ignored')));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'discipline_reports/r1'),
      decide('registrar1', 'ignored', { outcome: '' })));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'discipline_reports/r1'),
      decide('registrar1', 'ignored')));
  });
});
