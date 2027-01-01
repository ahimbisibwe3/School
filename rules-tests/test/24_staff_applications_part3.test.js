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
  it('the Registrar, the Bursar and the applicant cannot approve', async () => {
    await seed();
    for (const uid of ['registrar1', 'bursar1', 'tutor1']) {
      await assertFails(approve(uid));
    }
    const db = asUser('applicant1');
    await assertFails(setDoc(doc(db, 'staff/applicant1'), staffRecord('applicant1')));
  });
  it('approval needs a verified, waiting application', async () => {
    await seed({ verified: false });
    await assertFails(approve('principal1'));
    await seed({ status: 'rejected' });
    await assertFails(approve('principal1'));
    await env.withSecurityRulesDisabled(async (ctx) => deleteDoc(appRef(ctx.firestore(), 'applicant1')));
    await assertFails(approve('principal1'));
  });
  it('approval cannot change the name or email, or make a senior role', async () => {
    await seed();
    await assertFails(approve('principal1', { name: 'Someone Else' }));
    await assertFails(approve('principal1', { email: 'other@example.com' }));
    await assertFails(approve('principal1', { role: 'registrar' }));
    await assertFails(approve('principal1', { position: 'Principal' }));
    await assertFails(approve('principal1', { roles: ['principal'] }));
    await assertFails(approve('principal1', { roles: ['publisher', 'bursarAssistant', 'registrarAssistant', 'publisher'] }));
  });
  it('an application cannot be deleted without creating the staff record', async () => {
    await seed();
    await assertFails(deleteDoc(appRef(as('principal1'), 'applicant1')));
    await assertFails(deleteDoc(appRef(asUser('applicant1'), 'applicant1')));
  });
});
