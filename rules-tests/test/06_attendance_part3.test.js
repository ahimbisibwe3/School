'use strict';
const path = require('path');
const assert = require('assert');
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
  query,
  where,
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  newStaff,
  newPost,
  newTimetable,
  as,
  anon,
} = require('./_helpers');

describe('saved class tuition', () => {
  const saved = (uid, extra = {}) => ({
    programType: 'certificateNursing', year: 1, semester: 2, tuition: 1500000,
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const path = 'class_tuition/certificateNursing_Y1S2';
  it('rejects bad amounts, a wrong id, extra fields and deletion', async () => {
    for (const bad of [{ tuition: 0 }, { tuition: '1' }, { tuition: 1000000001 },
      { year: 2 }, { programType: 'law' }, { note: 'x' }]) {
      await assertFails(setDoc(doc(as('bursar1'), path), saved('bursar1', bad)));
    }
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1')));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
  });
});

describe('roles for custom-position staff', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const give = (uid, target, roles) =>
    updateDoc(doc(as(uid), `staff/${target}`), { roles, ...stamp(uid) });

  it('the principal and deputy assign and revoke roles on custom staff', async () => {
    for (const uid of ['principal1', 'deputy1']) {
      await assertSucceeds(give(uid, 'askari1', ['registrarAssistant']));
      await assertSucceeds(give(uid, 'askari1', []));
    }
  });

  it('nobody else assigns roles, and nobody assigns their own', async () => {
    for (const uid of ['registrar1', 'bursar1', 'tutor1', 'regasst1', 'askari1']) {
      await assertFails(give(uid, 'askari1', ['nurse']));
    }
    await assertFails(setDoc(doc(anon(), 'staff/askari1'), { roles: ['nurse'] }, { merge: true }));
  });

  it('roles come only from the catalogue, one at most', async () => {
    await assertFails(give('principal1', 'askari1', ['principal']));
    await assertFails(give('principal1', 'askari1', ['registrar']));
    await assertFails(give('principal1', 'askari1', ['deputyPrincipal']));
    await assertFails(give('principal1', 'askari1', ['nurse', 'registrarAssistant']));
    await assertFails(give('principal1', 'askari1', ['publisher']));
    await assertFails(give('principal1', 'askari1', ['x']));
    await assertFails(give('principal1', 'askari1', 'nurse'));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/askari1'), { roles: ['nurse'], status: 'suspended', ...stamp('principal1') }));
  });

  it('built-in accounts take no roles', async () => {
    for (const target of ['registrar1', 'bursar1', 'deputy1', 'principal1']) {
      await assertFails(give('principal1', target, ['nurse']));
    }
  });

  it('the Principal can no longer create a custom account by hand, with or without roles', async () => {
    const rec = { ...newStaff('principal1', 'staffMember'), position: 'Askari' };
    await assertFails(setDoc(doc(as('principal1'), 'staff/new1'), rec));
    await assertFails(setDoc(doc(as('principal1'), 'staff/new2'), { ...rec, roles: ['nurse'] }));
  });

  it('a custom member reads their own record, including roles', async () => {
    const snap = await assertSucceeds(getDoc(doc(as('regasst1'), 'staff/regasst1')));
    assert.deepStrictEqual(snap.data().roles, ['registrarAssistant']);
  });
});
