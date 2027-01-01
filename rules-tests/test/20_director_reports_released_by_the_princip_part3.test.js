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
  as,
} = require('./_helpers');

describe('Director reports (released by the Principal, read by Directors)', () => {
  const people = {
    principal1: { name: 'Principal', role: 'principal' },
    deputy1: { name: 'Deputy', role: 'deputyPrincipal' },
    director1: { name: 'Director1', role: 'director' },
  };
  const stampOf = (uid, extra = {}) => ({
    uid, name: people[uid].name, role: people[uid].role, initials: 'AB', ...extra,
  });
  const prep = (uid = 'principal1') => stampOf(uid, { type: 'typed' });
  const mark = (uid = 'principal1') => stampOf(uid, { mark: 'verified' });
  const release = (extra = {}) => ({
    type: 'academic',
    period: '2026-S1',
    version: 1,
    supersedes: '',
    title: 'Academic report, 2026 semester 1',
    note: 'Pass rates are steady.',
    figures: { students: 120, passRate: 87 },
    releasedBy: 'principal1',
    releasedByName: 'Principal',
    releasedByRole: 'principal',
    releasedAt: serverTimestamp(),
    preparedBy: prep('principal1'),
    ...extra,
  });
  const id = 'academic_2026-S1_v1';
  const seed = () =>
    env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'directorReports', id), release({ releasedAt: new Date() }));
    });
  it('Directors read the releases; others do not', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(as('director1'), 'directorReports', id)));
    await assertSucceeds(getDoc(doc(as('director2'), 'directorReports', id)));
    await assertSucceeds(getDocs(collection(as('director1'), 'directorReports')));
    await assertFails(getDoc(doc(as('director3'), 'directorReports', id)));
    for (const uid of ['registrar1', 'bursar1', 'askari1', 'tutor1', 'stu1']) {
      await assertFails(getDoc(doc(as(uid), 'directorReports', id)));
    }
  });
});
