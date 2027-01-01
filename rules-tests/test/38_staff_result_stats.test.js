'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, getDocs, setDoc, deleteDoc, collection, serverTimestamp } = require('firebase/firestore');
const { env, as, anon, student, guardian } = require('./_helpers');

// Staff-only publishing: the same percentages as the public figures, in their
// own collection. Public publishing is unchanged and still readable by all.
describe('staff-only result figures', () => {
  const figures = [{ kind: 'school', label: 'Whole school', passed: 60, failed: 30, missed: 10 }];
  const record = (key = 'S1', extra = {}) => ({
    semesterKey: key, figures, publishedAt: serverTimestamp(), ...extra,
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'staff_result_stats/S1'), { semesterKey: 'S1', figures, publishedAt: new Date() });
      await setDoc(doc(db, 'public_result_stats/S1'), { semesterKey: 'S1', figures, publishedAt: new Date() });
    });
  });

  it('active staff read it, custom staff and tutors included', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1', 'bursar1',
      'bursarasst1', 'askari1', 'publisher1', 'tutor1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'staff_result_stats/S1')));
      await assertSucceeds(getDocs(collection(as(uid), 'staff_result_stats')));
    }
  });

  it('suspended, terminated or pending staff, and Directors, cannot read it', async () => {
    for (const uid of ['registrar2', 'regasst2', 'deputy2', 'director1', 'director3',
      'tutor2', 'tutorP']) {
      await assertFails(getDoc(doc(as(uid), 'staff_result_stats/S1')));
      await assertFails(getDocs(collection(as(uid), 'staff_result_stats')));
    }
  });

  it('students, guardians and the public cannot read it', async () => {
    await assertFails(getDoc(doc(student('stu1'), 'staff_result_stats/S1')));
    await assertFails(getDoc(doc(guardian('g1', 'X', 'stu1'), 'staff_result_stats/S1')));
    await assertFails(getDoc(doc(anon(), 'staff_result_stats/S1')));
    await assertFails(getDocs(collection(anon(), 'staff_result_stats')));
  });

  it('only the Registrar and an active assistant publish it, and nobody deletes it', async () => {
    for (const uid of ['registrar1', 'regasst1']) {
      await assertSucceeds(setDoc(doc(as(uid), 'staff_result_stats/S2'), record('S2')));
      await assertSucceeds(setDoc(doc(as(uid), 'staff_result_stats/S1'), record('S1')));
    }
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'publisher1', 'tutor1',
      'director1', 'registrar2', 'regasst2', 'tutor2']) {
      await assertFails(setDoc(doc(as(uid), 'staff_result_stats/S3'), record('S3')));
    }
    await assertFails(setDoc(doc(student('stu1'), 'staff_result_stats/S3'), record('S3')));
    await assertFails(setDoc(doc(anon(), 'staff_result_stats/S3'), record('S3')));
    for (const uid of ['registrar1', 'regasst1', 'principal1']) {
      await assertFails(deleteDoc(doc(as(uid), 'staff_result_stats/S1')));
    }
  });

  it('the record keeps its shape: its own key, a short list, the server time', async () => {
    const db = as('registrar1');
    await assertFails(setDoc(doc(db, 'staff_result_stats/S4'), record('S5')));
    await assertFails(setDoc(doc(db, 'staff_result_stats/S4'), record('S4', { extra: 1 })));
    await assertFails(setDoc(doc(db, 'staff_result_stats/S4'), record('S4', { figures: 'x' })));
    await assertFails(setDoc(doc(db, 'staff_result_stats/S4'), record('S4', { publishedAt: new Date('2020-01-01') })));
    await assertFails(setDoc(doc(db, 'staff_result_stats/S4'),
      record('S4', { figures: Array(501).fill(figures[0]) })));
  });

  it('public figures stay readable by everyone', async () => {
    for (const db of [anon(), student('stu1'), as('askari1'), as('tutor2')]) {
      await assertSucceeds(getDoc(doc(db, 'public_result_stats/S1')));
    }
  });
});
