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

describe('staff collection', () => {
  it('signed-out users cannot read or list staff', async () => {
    await assertFails(getDoc(doc(anon(), 'staff/principal1')));
    await assertFails(getDocs(collection(anon(), 'staff')));
  });

  it('a staff member can read their own record', async () => {
    await assertSucceeds(getDoc(doc(as('registrar1'), 'staff/registrar1')));
    await assertSucceeds(getDoc(doc(as('bursar1'), 'staff/bursar1')));
  });

  it('a suspended staff member can still read their own record (login explains why)', async () => {
    await assertSucceeds(getDoc(doc(as('registrar2'), 'staff/registrar2')));
  });

  it('registrar and bursar cannot read another staff record or list staff', async () => {
    await assertFails(getDoc(doc(as('registrar1'), 'staff/principal1')));
    await assertFails(getDoc(doc(as('bursar1'), 'staff/registrar1')));
    await assertFails(getDocs(collection(as('registrar1'), 'staff')));
  });

  it('a tutor or any other signed-in user cannot read staff', async () => {
    await assertFails(getDoc(doc(as('tutor1'), 'staff/principal1')));
    await assertFails(getDocs(collection(as('tutor1'), 'staff')));
  });

  it('the principal can read any record and list staff', async () => {
    await assertSucceeds(getDoc(doc(as('principal1'), 'staff/bursar1')));
    await assertSucceeds(getDocs(collection(as('principal1'), 'staff')));
  });

  it('active and suspended staff cannot be deleted, even by the principal', async () => {
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/bursar1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/registrar2')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff/registrar1')));
  });

  it('a new user cannot make themselves staff (the old admin-takeover bug)', async () => {
    await assertFails(setDoc(doc(as('attacker'), 'staff/attacker'), newStaff('attacker', 'principal')));
    await assertFails(setDoc(doc(as('attacker'), 'staff/attacker'), newStaff('attacker', 'registrar')));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), { role: 'principal' }));
  });

  it('only the principal can create staff, and only registrar or bursar', async () => {
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff/new1'), newStaff('principal1', 'registrar')));
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff/new2'), newStaff('principal1', 'bursar')));
    await assertFails(setDoc(doc(as('principal1'), 'staff/new3'), newStaff('principal1', 'principal')));
    await assertFails(setDoc(doc(as('principal1'), 'staff/new8'), newStaff('principal1', 'deputyPrincipal')));
    await assertFails(setDoc(doc(as('registrar1'), 'staff/new4'), newStaff('registrar1', 'bursar')));
    await assertFails(setDoc(doc(as('bursar1'), 'staff/new5'), newStaff('bursar1', 'registrar')));
    await assertFails(setDoc(doc(as('tutor1'), 'staff/new6'), newStaff('tutor1', 'registrar')));
    await assertFails(setDoc(doc(anon(), 'staff/new7'), newStaff('principal1', 'registrar')));
  });

  it('the principal adds staff with a phone; a bad phone is refused', async () => {
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff/ph1'), { ...newStaff('principal1', 'registrar'), phone: '0700000000' }));
    await assertFails(setDoc(doc(as('principal1'), 'staff/ph2'), { ...newStaff('principal1', 'bursar'), phone: '123' }));
    await assertFails(setDoc(doc(as('principal1'), 'staff/ph3'), { ...newStaff('principal1', 'bursar'), phone: 700000000 }));
    await assertFails(setDoc(doc(as('principal1'), 'staff/ph4'), { ...newStaff('principal1', 'bursar'), phone: '0'.repeat(16) }));
  });

  it('a created staff record must be well-formed', async () => {
    const db = as('principal1');
    await assertFails(setDoc(doc(db, 'staff/bad1'), { ...newStaff('principal1', 'registrar'), status: 'suspended' }));
    await assertFails(setDoc(doc(db, 'staff/bad2'), { ...newStaff('principal1', 'registrar'), createdBy: 'someone-else' }));
    await assertFails(setDoc(doc(db, 'staff/bad3'), { ...newStaff('principal1', 'registrar'), extra: true }));
    await assertFails(setDoc(doc(db, 'staff/bad4'), { ...newStaff('principal1', 'registrar'), name: 'X' }));
    await assertFails(setDoc(doc(db, 'staff/bad5'), { ...newStaff('principal1', 'registrar'), email: 'not-an-email' }));
    await assertFails(setDoc(doc(db, 'staff/bad6'), { ...newStaff('principal1', 'registrar'), createdAt: new Date(0) }));
  });

  it('the principal cannot overwrite an existing staff record via create', async () => {
    await assertFails(setDoc(doc(as('principal1'), 'staff/principal1'), newStaff('principal1', 'registrar')));
  });

  it('the principal can suspend and reactivate others', async () => {
    const db = as('principal1');
    await assertSucceeds(updateDoc(doc(db, 'staff/bursar1'), statusChange('principal1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar2'), statusChange('principal1', 'active')));
  });

  it('the principal cannot change anything but status, nor themselves', async () => {
    const db = as('principal1');
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), { ...statusChange('principal1', 'suspended'), role: 'principal' }));
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), { ...statusChange('principal1', 'suspended'), name: 'Renamed' }));
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), statusChange('someone-else', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), statusChange('principal1', 'deleted')));
    await assertFails(updateDoc(doc(db, 'staff/principal1'), statusChange('principal1', 'suspended')));
  });

  it('other staff cannot change status, including un-suspending themselves', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/bursar1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(as('registrar2'), 'staff/registrar2'), statusChange('registrar2', 'active')));
    await assertFails(updateDoc(doc(as('bursar1'), 'staff/bursar1'), statusChange('bursar1', 'suspended')));
  });
});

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

describe('staff_positions (the list on the Staff screen)', () => {
  const newPosition = (createdBy, title = 'Askari') => ({
    title,
    createdAt: serverTimestamp(),
    createdBy,
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'staff_positions/pos1'), { title: 'Accountant', createdBy: 'principal1', createdAt: new Date() });
    });
  });

  it('anyone can read the list without signing in', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'staff_positions/pos1')));
    await assertSucceeds(getDocs(collection(anon(), 'staff_positions')));
  });

  it('the principal and the deputy can add a position', async () => {
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff_positions/a1'), newPosition('principal1')));
    await assertSucceeds(setDoc(doc(as('deputy1'), 'staff_positions/a2'), newPosition('deputy1', 'Clinical Instructor')));
  });

  it('nobody else can add a position', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'staff_positions/b1'), newPosition('registrar1')));
    await assertFails(setDoc(doc(as('bursar1'), 'staff_positions/b2'), newPosition('bursar1')));
    await assertFails(setDoc(doc(as('askari1'), 'staff_positions/b3'), newPosition('askari1')));
    await assertFails(setDoc(doc(as('tutor1'), 'staff_positions/b4'), newPosition('tutor1')));
    await assertFails(setDoc(doc(anon(), 'staff_positions/b5'), newPosition('principal1')));
    await assertFails(setDoc(doc(as('registrar2'), 'staff_positions/b6'), newPosition('registrar2')));
  });

  it('a position must be well-formed', async () => {
    const db = as('principal1');
    await assertFails(setDoc(doc(db, 'staff_positions/c1'), newPosition('principal1', 'A')));
    await assertFails(setDoc(doc(db, 'staff_positions/c2'), newPosition('principal1', 'x'.repeat(61))));
    await assertFails(setDoc(doc(db, 'staff_positions/c3'), newPosition('someone-else')));
    await assertFails(setDoc(doc(db, 'staff_positions/c4'), { ...newPosition('principal1'), extra: true }));
    await assertFails(setDoc(doc(db, 'staff_positions/c5'), { ...newPosition('principal1'), createdAt: new Date(0) }));
  });

  it('positions are never edited; the principal and deputy can remove them, nobody else', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff_positions/pos1'), { title: 'Renamed' }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff_positions/pos1')));
    await assertFails(deleteDoc(doc(as('askari1'), 'staff_positions/pos1')));
    await assertFails(deleteDoc(doc(anon(), 'staff_positions/pos1')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'staff_positions/pos1')));
  });
});
