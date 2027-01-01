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
