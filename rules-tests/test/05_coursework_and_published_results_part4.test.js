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
  it('the registrar adds, changes and removes one placement at a time', async () => {
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertSucceeds(item('registrar1', 'p2', place));
    await assertSucceeds(item('registrar1', 'p1', { ...place, hospital: 'Kawempe' }));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), path('p1'))));
    const left = await getDocs(collection(as('registrar1'), 'student_placements/ABC_1/items'));
    assert.deepStrictEqual(left.docs.map((d) => d.id), ['p2']);
  });
  it('a placement lies inside one semester: this one or the next, edges included', async () => {
    await assertSucceeds(item('registrar1', 'p1', { ...place, startDate: '2026-08-03', endDate: '2026-12-18' }));
    await assertSucceeds(item('registrar1', 'p2', { ...place, startDate: '2027-01-11', endDate: '2027-03-01' }));
  });
  it('not before, after or across the semesters, nor through the break', async () => {
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-07-01', endDate: '2026-09-01' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-01', endDate: '2026-12-30' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-20', endDate: '2027-01-05' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2027-05-01', endDate: '2027-06-30' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-01', endDate: '2027-02-01' }));
  });
  it('no placement while the semester dates are not set, or only this semester is', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/semester'), { startsOn: '2026-08-03', endsOn: '2026-12-18', nextStartsOn: null, nextEndsOn: null });
    });
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(item('registrar1', 'p2', { ...place, startDate: '2027-02-01', endDate: '2027-03-01' }));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'settings/semester'));
    });
    await assertFails(item('registrar1', 'p3', place));
  });
  it('a placement may last one day but never end before it starts', async () => {
    await assertSucceeds(item('registrar1', 'p1', { ...place, startDate: '2026-12-05', endDate: '2026-12-05' }));
    await assertFails(item('registrar1', 'p2', { ...place, startDate: '2026-12-14', endDate: '2026-12-01' }));
    await assertFails(item('registrar1', 'p1', { ...place, endDate: '2026-11-30' }));
  });
  it('dates must be real-looking days and the hospital named', async () => {
    await assertFails(item('registrar1', 'p1', { ...place, startDate: 'soon' }));
    await assertFails(item('registrar1', 'p1', { ...place, endDate: '' }));
    await assertFails(item('registrar1', 'p1', { ...place, hospital: '' }));
    await assertFails(item('registrar1', 'p1', { ...place, extra: 1 }));
  });
  it('only the registrar writes', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(item(uid, 'p1', place));
    }
    await assertFails(setDoc(doc(anon(), path('p1')), { admissionNumber: 'x' }));
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(deleteDoc(doc(as('principal1'), path('p1'))));
  });
  it('the old map on the key document is no longer written', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'student_placements/ABC_1'), {
      admissionNumber: 'ABC/1', placements: {}, updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_placements/ABC_1')));
  });
});
