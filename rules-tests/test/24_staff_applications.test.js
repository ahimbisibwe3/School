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
