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
  it('the Principal and Deputy reject with a reason; others cannot', async () => {
    await seed();
    await assertFails(reject('registrar1'));
    await assertFails(reject('principal1', { rejectionReason: '' }));
    await assertFails(reject('principal1', { decidedBy: 'deputy1' }));
    await assertSucceeds(reject('principal1'));
    await seed();
    await assertSucceeds(reject('deputy1'));
  });
  it('a rejected applicant can correct the details and apply again, nothing more', async () => {
    await seed({ status: 'rejected', rejectionReason: 'Wrong title' });
    const ref = appRef(asUser('applicant1'), 'applicant1');
    await assertFails(updateDoc(ref, { status: 'pending', verified: false }));
    await assertFails(updateDoc(ref, { status: 'pending', position: 'Principal' }));
    await assertFails(updateDoc(ref, { status: 'active' }));
    await assertFails(updateDoc(appRef(asUser('applicant2'), 'applicant1'), { status: 'pending' }));
    await assertSucceeds(updateDoc(ref, { status: 'pending', position: 'Cook', phone: '0711111111' }));
  });
  it('a waiting application cannot be edited by its applicant', async () => {
    await seed();
    await assertFails(updateDoc(appRef(asUser('applicant1'), 'applicant1'), { position: 'Cook' }));
  });
});
