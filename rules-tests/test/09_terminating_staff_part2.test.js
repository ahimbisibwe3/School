'use strict';
const path = require('path');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  writeBatch,
  query,
  where,
  serverTimestamp,
} = require('firebase/firestore');

const {
  env,
  subject,
  statusChange,
  staffTerminate,
  tutorTerminate,
  tutorSelfEnd,
  reinstate,
  as,
  seedTerminated,
  staffReinstate,
} = require('./_helpers');

const staffTutorTerminate = (uid, reason, extra = {}) =>
  tutorTerminate(uid, reason, { updatedAt: serverTimestamp(), updatedBy: uid, ...extra });

describe('who suspends whom', () => {
  it('suspending needs a sign-in from the last five minutes', async () => {
    const by = 'director1';
    const stale = env.authenticatedContext(by, { auth_time: Math.floor(Date.now() / 1000) - 3600 }).firestore();
    const fresh = env.authenticatedContext(by, { auth_time: Math.floor(Date.now() / 1000) - 10 }).firestore();
    await assertFails(updateDoc(doc(stale, 'staff/askari1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(fresh, 'staff/askari1'), statusChange(by, 'suspended')));
  });
  it('the Leading Director suspends and reactivates the Deputy, Registrar, Bursar and other staff', async () => {
    const by = 'director1';
    const db = as(by);
    await assertSucceeds(updateDoc(doc(db, 'staff/deputy1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/bursar1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/askari1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar2'), statusChange(by, 'active')));
  });
  it('a Director who is not leading cannot suspend anyone', async () => {
    const db = as('director2');
    await assertFails(updateDoc(doc(db, 'staff/deputy1'), statusChange('director2', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/registrar1'), statusChange('director2', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('director2', 'suspended')));
  });
  it('a suspended Director cannot suspend anyone', async () => {
    await assertFails(updateDoc(doc(as('director3'), 'staff/bursar1'), statusChange('director3', 'suspended')));
  });
  it('only the Leading Director suspends the Principal, and nobody else suspends a Director through this path', async () => {
    await assertFails(updateDoc(doc(as('director2'), 'staff/principal1'), statusChange('director2', 'suspended')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/principal1'), statusChange('director1', 'suspended')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/director1'), statusChange('director2', 'suspended')));
  });
  it('the Principal suspends the Registrar, Bursar and other staff, but not the Deputy', async () => {
    const db = as('principal1');
    await assertFails(updateDoc(doc(db, 'staff/deputy1'), statusChange('principal1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar1'), statusChange('principal1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/askari1'), statusChange('principal1', 'suspended')));
  });
  it('the Registrar suspends and reactivates his own assistants only', async () => {
    const db = as('registrar1');
    await assertSucceeds(updateDoc(doc(db, 'staff/regasst1'), statusChange('registrar1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/regasst2'), statusChange('registrar1', 'active')));
    await assertFails(updateDoc(doc(db, 'staff/bursarasst1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/regasst1'), staffTerminate('registrar1')));
  });
  it('the Bursar suspends and reactivates his own assistants only', async () => {
    const db = as('bursar1');
    await assertSucceeds(updateDoc(doc(db, 'staff/bursarasst1'), statusChange('bursar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/regasst1'), statusChange('bursar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/registrar1'), statusChange('bursar1', 'suspended')));
  });
  it('an assistant cannot suspend anyone', async () => {
    await assertFails(updateDoc(doc(as('regasst1'), 'staff/askari1'), statusChange('regasst1', 'suspended')));
    await assertFails(updateDoc(doc(as('bursarasst1'), 'staff/bursarasst1'), statusChange('bursarasst1', 'suspended')));
  });
  it('the Registrar and Bursar list only their own assistants; Directors read all staff', async () => {
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'staff'), where('roles', 'array-contains', 'registrarAssistant'))));
    await assertSucceeds(getDocs(query(collection(as('bursar1'), 'staff'), where('roles', 'array-contains', 'bursarAssistant'))));
    await assertFails(getDocs(query(collection(as('registrar1'), 'staff'), where('roles', 'array-contains', 'bursarAssistant'))));
    await assertFails(getDocs(collection(as('registrar1'), 'staff')));
    await assertSucceeds(getDocs(collection(as('director2'), 'staff')));
    await assertSucceeds(getDoc(doc(as('director2'), 'staff/askari1')));
  });
});
