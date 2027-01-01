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
} = require('firebase/firestore');

const {
  env,
  subject,
  newStaff,
  statusChange,
  as,
  anon,
} = require('./_helpers');

describe('deputy principal and custom positions (staff)', () => {
  const withPosition = (data, position) => ({ ...data, position });
  it('the deputy can read any staff record and list staff', async () => {
    await assertSucceeds(getDoc(doc(as('deputy1'), 'staff/bursar1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'staff/principal1')));
    await assertSucceeds(getDocs(collection(as('deputy1'), 'staff')));
  });
  it('custom-position staff can read only their own record and cannot list', async () => {
    await assertSucceeds(getDoc(doc(as('askari1'), 'staff/askari1')));
    await assertFails(getDoc(doc(as('askari1'), 'staff/bursar1')));
    await assertFails(getDocs(collection(as('askari1'), 'staff')));
  });
  it('the principal cannot appoint the deputy or add custom-position staff by hand', async () => {
    const db = as('principal1');
    await assertFails(setDoc(doc(db, 'staff/dep9'), newStaff('principal1', 'deputyPrincipal')));
    await assertFails(setDoc(doc(db, 'staff/ask9'), withPosition(newStaff('principal1', 'staffMember'), 'Askari')));
  });
  it('the deputy cannot add anyone: registrar, bursar, custom staff, another deputy or a principal', async () => {
    const db = as('deputy1');
    await assertFails(setDoc(doc(db, 'staff/n1'), newStaff('deputy1', 'registrar')));
    await assertFails(setDoc(doc(db, 'staff/n2'), newStaff('deputy1', 'bursar')));
    await assertFails(setDoc(doc(db, 'staff/n3'), withPosition(newStaff('deputy1', 'staffMember'), 'Accountant')));
    await assertFails(setDoc(doc(db, 'staff/n4'), newStaff('deputy1', 'deputyPrincipal')));
    await assertFails(setDoc(doc(db, 'staff/n5'), newStaff('deputy1', 'principal')));
  });
  it('nobody else can create staff, including custom-position staff', async () => {
    const rec = withPosition(newStaff('askari1', 'staffMember'), 'Askari');
    await assertFails(setDoc(doc(as('askari1'), 'staff/m1'), rec));
    await assertFails(setDoc(doc(as('registrar1'), 'staff/m2'), withPosition(newStaff('registrar1', 'staffMember'), 'Askari')));
    await assertFails(setDoc(doc(as('tutor1'), 'staff/m3'), withPosition(newStaff('tutor1', 'staffMember'), 'Askari')));
    await assertFails(setDoc(doc(anon(), 'staff/m4'), withPosition(newStaff('principal1', 'staffMember'), 'Askari')));
  });
  it('a custom position needs a sensible title, and only custom-position staff carry one', async () => {
    const db = as('principal1');
    await assertFails(setDoc(doc(db, 'staff/p1'), newStaff('principal1', 'staffMember')));
    await assertFails(setDoc(doc(db, 'staff/p2'), withPosition(newStaff('principal1', 'staffMember'), 'A')));
    await assertFails(setDoc(doc(db, 'staff/p3'), withPosition(newStaff('principal1', 'staffMember'), 'x'.repeat(61))));
    await assertFails(setDoc(doc(db, 'staff/p4'), withPosition(newStaff('principal1', 'staffMember'), 42)));
    await assertFails(setDoc(doc(db, 'staff/p5'), withPosition(newStaff('principal1', 'registrar'), 'Askari')));
  });
  it('the deputy can suspend and reactivate registrar, bursar and custom-position staff', async () => {
    const db = as('deputy1');
    await assertSucceeds(updateDoc(doc(db, 'staff/bursar1'), statusChange('deputy1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/askari1'), statusChange('deputy1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar2'), statusChange('deputy1', 'active')));
  });
  it('the deputy cannot touch the principal or the deputy record', async () => {
    const db = as('deputy1');
    await assertFails(updateDoc(doc(db, 'staff/principal1'), statusChange('deputy1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/deputy1'), statusChange('deputy1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/deputy2'), statusChange('deputy1', 'active')));
  });
  it('only the Leading Director can suspend or reactivate the deputy, never the principal', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/deputy1'), statusChange('principal1', 'suspended')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/deputy2'), statusChange('principal1', 'active')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/deputy1'), statusChange('director2', 'suspended')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/deputy1'), statusChange('director1', 'suspended')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/deputy2'), statusChange('director1', 'active')));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/deputy1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(as('askari1'), 'staff/deputy1'), statusChange('askari1', 'suspended')));
  });
  it('a suspended deputy loses all staff powers at once', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/deputy1'), statusChange('director1', 'suspended')));
    await assertFails(getDocs(collection(as('deputy1'), 'staff')));
    await assertFails(setDoc(doc(as('deputy1'), 'staff/late1'), newStaff('deputy1', 'registrar')));
    await assertFails(setDoc(doc(as('deputy1'), 'subjects/late2'), subject));
  });
  it('custom-position staff cannot change anyone\'s status', async () => {
    await assertFails(updateDoc(doc(as('askari1'), 'staff/bursar1'), statusChange('askari1', 'suspended')));
    await assertFails(updateDoc(doc(as('askari1'), 'staff/askari1'), statusChange('askari1', 'active')));
  });
});
