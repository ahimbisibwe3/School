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
  it('only the applicant and Principal level can read an application', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(appRef(ctx.firestore(), 'applicant1'), { ...application('applicant1'), createdAt: new Date() });
    });
    await assertSucceeds(getDoc(appRef(asUser('applicant1'), 'applicant1')));
    await assertSucceeds(getDoc(appRef(as('principal1'), 'applicant1')));
    await assertSucceeds(getDoc(appRef(as('deputy1'), 'applicant1')));
    await assertFails(getDoc(appRef(asUser('applicant2'), 'applicant1')));
    await assertFails(getDoc(appRef(as('registrar1'), 'applicant1')));
    await assertFails(getDoc(appRef(as('tutor1'), 'applicant1')));
    await assertSucceeds(getDocs(collection(as('principal1'), 'staff_applications')));
    await assertFails(getDocs(collection(as('registrar1'), 'staff_applications')));
  });
  it('the applicant can mark the email verified only when Firebase says it is', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(appRef(ctx.firestore(), 'applicant1'), { ...application('applicant1'), createdAt: new Date() });
    });
    await assertFails(updateDoc(appRef(asUser('applicant1'), 'applicant1'), { verified: true }));
    await assertFails(updateDoc(appRef(asUser('applicant1', { email_verified: true }), 'applicant1'),
      { verified: true, status: 'active' }));
    await assertFails(updateDoc(appRef(asUser('applicant2', { email_verified: true }), 'applicant1'), { verified: true }));
    await assertSucceeds(updateDoc(appRef(asUser('applicant1', { email_verified: true }), 'applicant1'), { verified: true }));
  });
  it('the Principal and Deputy approve a verified application, with roles', async () => {
    await seed();
    await assertSucceeds(approve('principal1', { roles: ['bursarAssistant'] }));
    await seed();
    await env.withSecurityRulesDisabled(async (ctx) => deleteDoc(doc(ctx.firestore(), 'staff/applicant1')));
    await assertSucceeds(approve('deputy1'));
  });
  it('approval may carry the applicant\'s own phone, and no other', async () => {
    await seed();
    await assertSucceeds(approve('principal1', { phone: '0700000000' }));
    await seed();
    await env.withSecurityRulesDisabled(async (ctx) => deleteDoc(doc(ctx.firestore(), 'staff/applicant1')));
    await assertFails(approve('principal1', { phone: '0799999999' }));
  });
});
