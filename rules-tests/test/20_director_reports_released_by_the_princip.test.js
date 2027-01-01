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
  it('the Principal and the Deputy release a report', async () => {
    await assertSucceeds(setDoc(doc(as('principal1'), 'directorReports', id), release()));
    await assertSucceeds(setDoc(doc(as('deputy1'), 'directorReports', 'academic_2026-S2_v1'),
      release({ period: '2026-S2', releasedBy: 'deputy1', releasedByName: 'Deputy', releasedByRole: 'deputyPrincipal', preparedBy: prep('deputy1') })));
  });
  it('every release carries its preparer\'s own typed stamp', async () => {
    const ref = doc(as('principal1'), 'directorReports', id);
    const { preparedBy, ...without } = release();
    await assertFails(setDoc(ref, without));
    await assertFails(setDoc(ref, release({ preparedBy: prep('deputy1') })));
    await assertFails(setDoc(ref, release({ preparedBy: { ...prep('principal1'), name: 'Someone Else' } })));
    await assertFails(setDoc(ref, release({ preparedBy: { ...prep('principal1'), type: 'drawn' } })));
    await assertFails(setDoc(ref, release({ preparedBy: { ...prep('principal1'), initials: '' } })));
    await assertFails(setDoc(ref, release({ preparedBy: { ...prep('principal1'), initials: 'ABCDEFG' } })));
    await assertSucceeds(setDoc(ref, release()));
  });
  it('the Principal\'s approval of the Deputy\'s release carries his verification mark', async () => {
    const ref = doc(as('principal1'), 'directorReports', id);
    const approved = (extra = {}) => release({ preparedBy: prep('deputy1'), verifiedBy: mark('principal1'), ...extra });
    // Someone else's work without the mark, or a mark on his own work.
    await assertFails(setDoc(ref, release({ preparedBy: prep('deputy1') })));
    await assertFails(setDoc(ref, release({ verifiedBy: mark('principal1') })));
    // A mark by someone else, a wrong mark, or a preparer who is not the Deputy.
    await assertFails(setDoc(ref, approved({ verifiedBy: mark('deputy1') })));
    await assertFails(setDoc(ref, approved({ verifiedBy: { ...mark('principal1'), mark: 'approved' } })));
    await assertFails(setDoc(ref, approved({ preparedBy: prep('director1') })));
    await assertSucceeds(setDoc(ref, approved()));
  });
  it('the Deputy cannot verify a release, not even their own', async () => {
    const ref = doc(as('deputy1'), 'directorReports', id);
    const asDeputy = (extra = {}) => release({ releasedBy: 'deputy1', releasedByName: 'Deputy', releasedByRole: 'deputyPrincipal', ...extra });
    await assertFails(setDoc(ref, asDeputy({ preparedBy: prep('deputy1'), verifiedBy: mark('deputy1') })));
    await assertFails(setDoc(ref, asDeputy({ preparedBy: prep('principal1'), verifiedBy: mark('deputy1') })));
    await assertSucceeds(setDoc(ref, asDeputy({ preparedBy: prep('deputy1') })));
  });
  it('nobody else releases one, and a Director cannot write their own', async () => {
    for (const uid of ['director1', 'director2', 'registrar1', 'bursar1', 'askari1', 'deputy2', 'tutor1', 'stu1']) {
      await assertFails(setDoc(doc(as(uid), 'directorReports', id), release({ releasedBy: uid })));
    }
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'directorReports', id), release()));
  });
});
