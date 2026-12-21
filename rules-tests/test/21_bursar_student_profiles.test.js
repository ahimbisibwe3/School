'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, serverTimestamp } = require('firebase/firestore');
const { as, anon } = require('./_helpers');

describe('bursar student profile copy', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const profile = (uid, extra = {}) => ({
    setNumber: 15, intake: 'JAN27', status: 'Active', dateOfBirth: '2001-03-27',
    district: 'Mbarara', phone: '0772000111', guardianName: 'Parent', ...stamp(uid), ...extra,
  });
  const path = 'bursar_student_profiles/ADM_JAN27_DND_001';

  it('only the bursar side writes it', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), path), profile('bursar1')));
    await assertFails(setDoc(doc(as('registrar1'), path), profile('registrar1')));
    await assertFails(setDoc(doc(as('tutor1'), path), profile('tutor1')));
    await assertFails(setDoc(doc(anon(), path), profile('bursar1')));
  });

  it('rejects results-like fields, photos, long values and a missing stamp', async () => {
    await assertFails(setDoc(doc(as('bursar1'), path), profile('bursar1', { gpa: 3.5 })));
    await assertFails(setDoc(doc(as('bursar1'), path), profile('bursar1', { officialPhoto: 'x' })));
    await assertFails(setDoc(doc(as('bursar1'), path), profile('bursar1', { phone: '1'.repeat(31) })));
    await assertFails(setDoc(doc(as('bursar1'), path), { intake: 'JAN27' }));
  });

  it('bursar and principal read it; registrar, tutors and the public do not', async () => {
    await setDoc(doc(as('bursar1'), path), profile('bursar1'));
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertFails(getDoc(doc(as('registrar1'), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
    await assertFails(getDoc(doc(anon(), path)));
  });
});
