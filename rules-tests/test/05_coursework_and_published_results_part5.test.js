'use strict';
const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
  deleteField,
  arrayUnion,
  arrayRemove,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('clinical placements', () => {
  const path = (id) => `student_placements/ABC_1/items/${id}`;
  const item = (uid, id, value) =>
    setDoc(doc(as(uid), path(id)), { admissionNumber: 'ABC/1', ...value, updatedBy: uid, updatedAt: serverTimestamp() });
  const place = { hospital: 'Mulago', activities: 'Rounds', experience: 'Triage', startDate: '2026-12-01', endDate: '2026-12-14' };
  const calendar = { startsOn: '2026-08-03', endsOn: '2026-12-18', nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28' };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/semester'), calendar);
    });
  });
  it('read by staff, not by the public', async () => {
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(getDoc(doc(anon(), path('p1'))));
    await assertSucceeds(getDoc(doc(as('registrar1'), path('p1'))));
    await assertSucceeds(getDoc(doc(as('principal1'), path('p1'))));
    await assertFails(getDocs(collection(anon(), 'student_placements/ABC_1/items')));
    await assertFails(getDocs(collection(anon(), 'student_placements')));
  });
});

describe('coursework settings', () => {
  const path = 'settings/coursework';
  const saved = (uid, extra = {}) => ({
    passPercent: 50,
    bands: [{ grade: 'F', min: 0 }, { grade: 'A+', min: 90 }],
    defaultComponents: [{ key: 'coursework', label: 'Coursework', max: 100 }],
    subjectComponents: {},
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });

  it('the registrar edits them; records staff and active tutors read them', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), path), saved('registrar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), path), saved('registrar1', { passPercent: 55 })));
    await assertSucceeds(getDoc(doc(as('registrar1'), path)));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('tutor1'), path)));
  });

  it('nobody else edits them, and strangers do not read them', async () => {
    for (const uid of ['principal1', 'bursar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), saved(uid)));
    }
    await assertFails(getDoc(doc(as('bursar1'), path)));
    await assertFails(getDoc(doc(anon(), path)));
  });

  it('rejects a bad pass mark, empty parts, extra fields and deletion', async () => {
    const write = (extra) => setDoc(doc(as('registrar1'), path), saved('registrar1', extra));
    await assertFails(write({ passPercent: 0 }));
    await assertFails(write({ passPercent: 101 }));
    await assertFails(write({ bands: [] }));
    await assertFails(write({ defaultComponents: [] }));
    await assertFails(write({ extra: 1 }));
    await assertSucceeds(write({}));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });
});
