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
  it('the release names the sender truthfully and carries the server time', async () => {
    const ref = doc(as('principal1'), 'directorReports', id);
    await assertFails(setDoc(ref, release({ releasedBy: 'deputy1' })));
    await assertFails(setDoc(ref, release({ releasedByName: 'Someone Else' })));
    await assertFails(setDoc(ref, release({ releasedByRole: 'director' })));
    // A client clock is never the server time. A minute in the past cannot
    // equal request.time by chance, which `new Date()` could when the emulator
    // handled the write in the same millisecond.
    await assertFails(setDoc(ref, release({ releasedAt: new Date(Date.now() - 60000) })));
  });
  it('the id, type, period and fields must be well formed', async () => {
    const ref = doc(as('principal1'), 'directorReports', id);
    await assertFails(setDoc(ref, release({ type: 'Gossip!' })));
    await assertFails(setDoc(ref, release({ type: 'x' })));
    await assertFails(setDoc(ref, release({ typeName: 'a'.repeat(61) })));
    await assertFails(setDoc(ref, release({ from: 'July' })));
    await assertFails(setDoc(ref, release({ adjusted: 'a lot' })));
    await assertFails(setDoc(ref, release({ period: 'last term' })));
    await assertFails(setDoc(ref, release({ title: '' })));
    await assertFails(setDoc(ref, release({ figures: 'many' })));
    await assertFails(setDoc(ref, release({ extra: true })));
    await assertFails(setDoc(doc(as('principal1'), 'directorReports', 'whatever'), release()));
    await assertFails(setDoc(doc(as('principal1'), 'directorReports', 'academic_2026-S1_v2'), release()));
  });
  it('the Principal may name his own report type and period, and the dates it covers', async () => {
    const mine = release({
      type: 'health-safety', typeName: 'Health and safety', period: '2026-07',
      from: '2026-07-06', to: '2026-12-15',
      adjusted: ['students (edited)', 'incidents (added)'],
    });
    await assertSucceeds(setDoc(doc(as('principal1'), 'directorReports', 'health-safety_2026-07_v1'), mine));
  });
  it('a released report is immutable; a change is the next version', async () => {
    await seed();
    const mine = doc(as('principal1'), 'directorReports', id);
    await assertFails(updateDoc(mine, { note: 'edited later' }));
    await assertFails(deleteDoc(mine));
    await assertFails(deleteDoc(doc(as('director1'), 'directorReports', id)));
    await assertFails(setDoc(mine, release()));
    const v2 = (extra) => release({ version: 2, supersedes: id, ...extra });
    await assertFails(setDoc(doc(as('principal1'), 'directorReports', 'academic_2026-S1_v2'), v2({ supersedes: '' })));
    await assertSucceeds(setDoc(doc(as('principal1'), 'directorReports', 'academic_2026-S1_v2'), v2()));
  });
  it('a version cannot skip ahead', async () => {
    await seed();
    await assertFails(setDoc(doc(as('principal1'), 'directorReports', 'academic_2026-S1_v3'),
      release({ version: 3, supersedes: id })));
  });
});
