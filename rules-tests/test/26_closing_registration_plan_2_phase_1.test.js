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
} = require('firebase/firestore');

const {
  env,
  newStaff,
  numberKey,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('closing registration (Plan 2, phase 1)', () => {
  const asUser = (uid) =>
    env.authenticatedContext(uid, { email: `${uid}@example.com` }).firestore();
  const regRef = (db) => doc(db, 'system/registration');
  const sw = (uid, open = false, extra = {}) => ({
    open, changedBy: uid, changedAt: serverTimestamp(), ...extra,
  });
  const close = async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'system/registration'), {
        open: false, changedBy: 'principal1', changedAt: new Date(),
      });
    });
  };
  const tutor = { name: 'New Tutor', email: 'newtutor@example.com', status: 'pending' };
  // A tutor applies as staff with the position Tutor (no new tutors records).
  const tutorApplication = (uid) => ({ ...application(uid), position: 'Tutor' });
  const application = (uid) => ({
    name: 'Mary Matron', email: `${uid}@example.com`, phone: '0700000000',
    position: 'Matron', description: '', isOther: false, status: 'pending',
    verified: false, createdAt: serverTimestamp(),
  });

  it('only the principal or deputy close and reopen it', async () => {
    await assertSucceeds(setDoc(regRef(as('principal1')), sw('principal1')));
    await assertSucceeds(setDoc(regRef(as('deputy1')), sw('deputy1', true)));
    for (const uid of ['registrar1', 'bursar1', 'tutor1', 'director1', 'regasst1', 'deputy2']) {
      await assertFails(setDoc(regRef(as(uid)), sw(uid)));
    }
    await assertFails(setDoc(regRef(anon()), sw('principal1')));
  });

  it('the switch must be well formed, and cannot be deleted', async () => {
    const db = as('principal1');
    await assertFails(setDoc(regRef(db), sw('principal1', 'no')));
    await assertFails(setDoc(regRef(db), sw('deputy1')));
    await assertFails(setDoc(regRef(db), sw('principal1', false, { changedAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(regRef(db), sw('principal1', false, { note: 'x' })));
    await assertSucceeds(setDoc(regRef(db), sw('principal1')));
    await assertFails(deleteDoc(regRef(db)));
  });

  it('anyone can read the switch, but nobody can list system', async () => {
    await close();
    await assertSucceeds(getDoc(regRef(anon())));
    await assertFails(getDocs(collection(anon(), 'system')));
  });

  it('open by default: staff and tutors (as staff, position Tutor) can register', async () => {
    await assertFails(setDoc(doc(asUser('newtutor'), 'tutors/newtutor'), tutor));
    await assertSucceeds(setDoc(doc(asUser('newtutor'), 'staff_applications/newtutor'), tutorApplication('newtutor')));
    await assertSucceeds(setDoc(doc(asUser('applicant1'), 'staff_applications/applicant1'), application('applicant1')));
  });

  it('closed: no new tutor and no new staff application', async () => {
    await close();
    await assertFails(setDoc(doc(asUser('newtutor'), 'staff_applications/newtutor'), tutorApplication('newtutor')));
    await assertFails(setDoc(doc(asUser('applicant1'), 'staff_applications/applicant1'), application('applicant1')));
  });

  it('closed: the principal still adds the deputy, registrar and bursar', async () => {
    await close();
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff/newreg'), newStaff('principal1', 'registrar')));
  });

  it('reopened: registration works again', async () => {
    await close();
    await assertSucceeds(setDoc(regRef(as('deputy1')), sw('deputy1', true)));
    await assertSucceeds(setDoc(doc(asUser('newtutor'), 'staff_applications/newtutor'), tutorApplication('newtutor')));
  });
});
