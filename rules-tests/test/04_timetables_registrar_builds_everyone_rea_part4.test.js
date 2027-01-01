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
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  newTimetable,
  ttEdit,
  as,
  anon,
} = require('./_helpers');

describe('staff details edit', () => {
  const details = (uid, fields) => ({
    ...fields,
    updatedAt: serverTimestamp(),
    updatedBy: uid,
  });
  it('registrars, bursars, tutors and strangers cannot edit staff', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/bursar1'), details('registrar1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(as('bursar1'), 'staff/registrar1'), details('bursar1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(as('tutor1'), 'staff/registrar1'), details('tutor1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(anon(), 'staff/registrar1'), { name: 'Nope' }));
  });
});
