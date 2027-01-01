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
  as,
  anon,
} = require('./_helpers');

describe('staff applications', () => {
  const asUser = (uid, claims = {}) =>
    env.authenticatedContext(uid, { email: `${uid}@example.com`, ...claims }).firestore();
  const application = (uid, fields = {}) => ({
    name: 'Mary Matron',
    email: `${uid}@example.com`,
    phone: '0700000000',
    position: 'Matron',
    description: '',
    isOther: false,
    status: 'pending',
    verified: false,
    createdAt: serverTimestamp(),
    ...fields,
  });
  const appRef = (db, uid) => doc(db, `staff_applications/${uid}`);
  const seed = async (fields = {}) => env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(appRef(ctx.firestore(), 'applicant1'),
      { ...application('applicant1', { verified: true }), createdAt: new Date(), ...fields });
  });
  const staffRecord = (by, fields = {}) => ({
    name: 'Mary Matron',
    email: 'applicant1@example.com',
    role: 'staffMember',
    position: 'Matron',
    status: 'active',
    createdAt: serverTimestamp(),
    createdBy: by,
    ...fields,
  });
  const approve = (uid, fields) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'staff/applicant1'), staffRecord(uid, fields));
    batch.delete(appRef(db, 'applicant1'));
    return batch.commit();
  };
  const reject = (uid, fields = {}) => updateDoc(appRef(as(uid), 'applicant1'), {
    status: 'rejected', rejectionReason: 'Not a staff member', decidedBy: uid, decidedAt: serverTimestamp(), ...fields,
  });
  it('a new person can apply for themselves, as pending', async () => {
    await assertSucceeds(setDoc(appRef(asUser('applicant1'), 'applicant1'), application('applicant1')));
  });
  it('nobody can apply for someone else, or while signed out', async () => {
    await assertFails(setDoc(appRef(asUser('applicant1'), 'applicant2'), application('applicant2')));
    await assertFails(setDoc(appRef(anon(), 'applicant1'), application('applicant1')));
  });
  it('cannot apply before the school is set up', async () => {
    await env.clearFirestore();
    await assertFails(setDoc(appRef(asUser('applicant1'), 'applicant1'), application('applicant1')));
  });
  it('cannot apply as approved, verified or with extra fields', async () => {
    const db = asUser('applicant1');
    await assertFails(setDoc(appRef(db, 'applicant1'), application('applicant1', { status: 'active' })));
    await assertFails(setDoc(appRef(db, 'applicant1'), application('applicant1', { verified: true })));
    await assertFails(setDoc(appRef(db, 'applicant1'), application('applicant1', { role: 'principal' })));
    // A fixed past time, never "now": the rule needs createdAt to equal the
    // server's request.time, and a client clock reading taken a moment ago
    // can land on the very same millisecond and wrongly pass.
    await assertFails(setDoc(appRef(db, 'applicant1'), application('applicant1', { createdAt: new Date('2020-01-01T00:00:00Z') })));
  });
  it('cannot use a different email from the sign-in', async () => {
    await assertFails(setDoc(appRef(asUser('applicant1'), 'applicant1'),
      application('applicant1', { email: 'other@example.com' })));
  });
  it('cannot apply for a senior position', async () => {
    for (const position of ['Principal', 'deputy principal', ' Registrar ', 'BURSAR', 'Director']) {
      await assertFails(setDoc(appRef(asUser('applicant1'), 'applicant1'), application('applicant1', { position })));
    }
  });
  it('cannot apply when already staff or a tutor', async () => {
    await assertFails(setDoc(appRef(asUser('registrar1'), 'registrar1'), application('registrar1')));
    await assertFails(setDoc(appRef(asUser('tutor1'), 'tutor1'), application('tutor1')));
  });
});
