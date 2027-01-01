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
  deleteField,
  Bytes,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('staff and tutor profiles', () => {
  const profile = (extra = {}) => ({ phone: '0700000000', updatedAt: serverTimestamp(), ...extra });
  const photo = (size = 10) => Bytes.fromUint8Array(new Uint8Array(size));
  const ref = (who, uid) => doc(as(who), `profiles/${uid}`);
  const seed = (uid) => env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `profiles/${uid}`),
      { phone: '1', photo: photo(), updatedAt: new Date() });
  });

  it('everyone writes only their own, within the size cap', async () => {
    for (const uid of ['principal1', 'registrar1', 'bursar1', 'askari1', 'tutor1']) {
      await assertSucceeds(setDoc(ref(uid, uid), profile({ photo: photo() })));
    }
    await assertFails(setDoc(ref('registrar1', 'bursar1'), profile()));
    await assertFails(setDoc(ref('bursar1', 'bursar1'), profile({ photo: photo(204801) })));
    await assertFails(setDoc(ref('bursar1', 'bursar1'), profile({ role: 'x' })));
    await assertFails(setDoc(ref('tutor2', 'tutor2'), profile()));
    await assertFails(setDoc(ref('tutorP', 'tutorP'), profile()));
    await assertFails(setDoc(ref('stranger', 'stranger'), profile()));
  });

  it('each reader group sees only what it should', async () => {
    await seed('bursar1');
    await seed('tutor1');
    for (const who of ['bursar1', 'principal1', 'deputy1', 'director1']) {
      await assertSucceeds(getDoc(ref(who, 'bursar1')));
    }
    await assertSucceeds(getDoc(ref('registrar1', 'tutor1')));
    await assertFails(getDoc(ref('registrar1', 'bursar1')));
    await assertFails(getDoc(ref('askari1', 'tutor1')));
    await assertFails(getDoc(ref('tutor1', 'bursar1')));
    await assertFails(getDocs(collection(as('principal1'), 'profiles')));
  });

  it('nobody but the owner can remove or change a photo', async () => {
    await seed('tutor1');
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'director1']) {
      await assertFails(updateDoc(ref(uid, 'tutor1'), { photo: deleteField(), updatedAt: serverTimestamp() }));
      await assertFails(updateDoc(ref(uid, 'tutor1'), { phone: '2', updatedAt: serverTimestamp() }));
      await assertFails(updateDoc(ref(uid, 'tutor1'), { photo: photo(), updatedAt: serverTimestamp() }));
    }
  });
});
