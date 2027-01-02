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

describe('the Directors and the Principal', () => {
  const stamp = (by, extra) => ({ ...extra, updatedBy: by, updatedAt: serverTimestamp() });
  const proposal = (extra = {}) => ({
    principalUid: 'principal1',
    replacementName: 'New Principal',
    replacementEmail: 'next@example.com',
    reason: 'resigned',
    note: '',
    approvals: ['director1'],
    state: 'open',
    createdBy: 'director1',
    createdAt: serverTimestamp(),
    ...extra,
  });
  const path = 'principal_terminations/p1';
  const seed = (approvals) =>
    env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'director_roster/current'), { uids: ['director1', 'director2'] });
      if (approvals) await setDoc(doc(db, path), proposal({ approvals, createdAt: new Date() }));
    });
  const execute = (by = 'director1', email = 'next@example.com') => {
    const db = as(by);
    const batch = writeBatch(db);
    batch.update(doc(db, 'staff/principal1'), stamp(by, {
      status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: by,
      terminationReason: 'resigned', terminationProposal: 'p1',
    }));
    batch.set(doc(db, 'staff/next1'), {
      name: 'New Principal', email, role: 'principal', status: 'active',
      createdAt: serverTimestamp(), createdBy: by,
    });
    batch.update(doc(db, path), { state: 'executed', closedAt: serverTimestamp(), newPrincipalUid: 'next1' });
    return batch.commit();
  };
  it('the Leading Director alone suspends and reinstates the Principal', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/principal1'), stamp('director1', { status: 'suspended', suspendedRank: 3 })));
    await assertFails(updateDoc(doc(as('director2'), 'staff/principal1'), stamp('director2', { status: 'active' })));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/principal1'), stamp('director1', { status: 'active' })));
  });
  it('only the Leading Director proposes, and cannot pre-fill approvals', async () => {
    await seed();
    await assertFails(setDoc(doc(as('director2'), path), proposal({ approvals: ['director2'], createdBy: 'director2' })));
    await assertFails(setDoc(doc(as('director1'), path), proposal({ approvals: ['director1', 'director2'] })));
    await assertFails(setDoc(doc(as('director1'), path), proposal({ replacementEmail: '' })));
    await assertSucceeds(setDoc(doc(as('director1'), path), proposal()));
  });
  it('a Director adds only their own approval', async () => {
    await seed(['director1']);
    await assertFails(updateDoc(doc(as('director1'), path), { approvals: ['director1', 'director2'] }));
    await assertFails(updateDoc(doc(as('director2'), path), { approvals: ['director1', 'director2'], replacementEmail: 'x@example.com' }));
    await assertSucceeds(updateDoc(doc(as('director2'), path), { approvals: ['director1', 'director2'] }));
  });
  it('termination needs every Director and the named replacement', async () => {
    await seed(['director1']);
    await assertFails(execute());
    await seed(['director1', 'director2']);
    await assertFails(execute('director1', 'other@example.com'));
    await assertFails(execute('director2'));
    await assertSucceeds(execute());
  });
  it('the Principal cannot be terminated without executing a proposal', async () => {
    await seed(['director1', 'director2']);
    await assertFails(updateDoc(doc(as('director1'), 'staff/principal1'), stamp('director1', {
      status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'director1',
      terminationReason: 'resigned', terminationProposal: 'p1',
    })));
  });
  it('the roster only grows, by real Directors', async () => {
    await seed();
    const roster = doc(as('director1'), 'director_roster/current');
    await assertFails(updateDoc(roster, { uids: ['director1'] }));
    await assertFails(updateDoc(roster, { uids: ['director1', 'director2', 'registrar1'] }));
    await assertSucceeds(updateDoc(roster, { uids: ['director1', 'director2', 'director3'] }));
  });
});
