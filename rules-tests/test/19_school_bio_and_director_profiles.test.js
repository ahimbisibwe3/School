'use strict';
const path = require('path');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  as,
  anon,
} = require('./_helpers');

describe('school bio and Director profiles', () => {
  const code = (value, verified = false) => ({ label: 'Code', value, verified });
  const bio = (by, extra = {}) => ({
    name: 'configsch',
    motto: 'A school motto',
    address: 'configsch',
    phone: '0700000000',
    email: 'school@example.com',
    yearFounded: 2005,
    codes: { moes: code('ME/VOC/071', true), unmc: code(''), uhpab: code('U001') },
    updatedAt: serverTimestamp(),
    updatedBy: by,
    ...extra,
  });
  const profile = (extra = {}) => ({
    phone: '0700000000', address: 'Kampala', updatedAt: serverTimestamp(), ...extra,
  });

  it('the Leading Director writes the school bio and anyone can read it', async () => {
    await assertSucceeds(setDoc(doc(as('director1'), 'school/bio'), bio('director1')));
    await assertSucceeds(getDoc(doc(anon(), 'school/bio')));
  });

  it('nobody else can write the school bio', async () => {
    for (const who of ['director2', 'director3', 'principal1', 'registrar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(who), 'school/bio'), bio(who)));
    }
    await assertFails(setDoc(doc(anon(), 'school/bio'), bio('anon')));
  });

  it('a bad bio is refused, including a blank code marked verified', async () => {
    const db = as('director1');
    const bad = [
      { codes: { moes: code('', true), unmc: code(''), uhpab: code('') } },
      { codes: { moes: code('a') } },
      { yearFounded: '2005' },
      { extra: 1 },
      { updatedBy: 'someoneelse' },
    ];
    for (const extra of bad) {
      await assertFails(setDoc(doc(db, 'school/bio'), bio('director1', extra)));
    }
  });

  it('a Director writes only their own profile; others cannot read it', async () => {
    await assertSucceeds(setDoc(doc(as('director2'), 'director_profiles/director2'), profile()));
    await assertSucceeds(getDoc(doc(as('director1'), 'director_profiles/director2')));
    await assertFails(setDoc(doc(as('director1'), 'director_profiles/director2'), profile()));
    await assertFails(setDoc(doc(as('principal1'), 'director_profiles/principal1'), profile()));
    await assertFails(getDoc(doc(as('principal1'), 'director_profiles/director2')));
    await assertFails(setDoc(doc(as('director2'), 'director_profiles/director2'), profile({ extra: 1 })));
  });

  it('a Director corrects their own name only, and can look up the Principal', async () => {
    const stamp = { updatedAt: serverTimestamp(), updatedBy: 'director2' };
    await assertSucceeds(updateDoc(doc(as('director2'), 'staff/director2'), { name: 'New Name', ...stamp }));
    await assertFails(updateDoc(doc(as('director2'), 'staff/director2'), { name: 'New Name', leading: true, ...stamp }));
    await assertSucceeds(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'principal'))));
  });
});
