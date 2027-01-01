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

describe('deputy terminations (all Directors together)', () => {
  const stamp = (by, extra) => ({ ...extra, updatedBy: by, updatedAt: serverTimestamp() });
  const proposal = (extra = {}) => ({
    deputyUid: 'deputy1',
    reason: 'resigned',
    note: '',
    approvals: ['director1'],
    state: 'open',
    createdBy: 'director1',
    createdAt: serverTimestamp(),
    ...extra,
  });
  const path = 'deputy_terminations/d1';
  const seed = (approvals) =>
    env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'director_roster/current'), { uids: ['director1', 'director2'] });
      if (approvals) await setDoc(doc(db, path), proposal({ approvals, createdAt: new Date() }));
    });
  const execute = (by = 'director1', reason = 'resigned') => {
    const db = as(by);
    const batch = writeBatch(db);
    batch.update(doc(db, 'staff/deputy1'), stamp(by, {
      status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: by,
      terminationReason: reason, terminationProposal: 'd1',
    }));
    batch.update(doc(db, path), { state: 'executed', closedAt: serverTimestamp() });
    return batch.commit();
  };

  it('only the Leading Director proposes, and cannot pre-fill approvals', async () => {
    await seed();
    await assertFails(setDoc(doc(as('director2'), path), proposal({ approvals: ['director2'], createdBy: 'director2' })));
    await assertFails(setDoc(doc(as('principal1'), path), proposal({ approvals: ['principal1'], createdBy: 'principal1' })));
    await assertFails(setDoc(doc(as('director1'), path), proposal({ approvals: ['director1', 'director2'] })));
    await assertFails(setDoc(doc(as('director1'), path), proposal({ deputyUid: 'principal1' })));
    await assertSucceeds(setDoc(doc(as('director1'), path), proposal()));
  });

  it('a Director adds only their own approval', async () => {
    await seed(['director1']);
    await assertFails(updateDoc(doc(as('director1'), path), { approvals: ['director1', 'director2'] }));
    await assertFails(updateDoc(doc(as('principal1'), path), { approvals: ['director1', 'principal1'] }));
    await assertSucceeds(updateDoc(doc(as('director2'), path), { approvals: ['director1', 'director2'] }));
  });

  it('termination needs every Director, and only the Leading Director completes it', async () => {
    await seed(['director1']);
    await assertFails(execute());
    await seed(['director1', 'director2']);
    await assertFails(execute('director2'));
    await assertFails(execute('director1', 'dismissed'));
    await assertSucceeds(execute());
  });

  it('the Deputy cannot be terminated without executing a proposal', async () => {
    await seed(['director1', 'director2']);
    const terminate = (by) => updateDoc(doc(as(by), 'staff/deputy1'), stamp(by, {
      status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: by,
      terminationReason: 'resigned', terminationProposal: 'd1',
    }));
    await assertFails(terminate('director1'));
    await assertFails(terminate('principal1'));
  });

  it('only Directors read proposals', async () => {
    await seed(['director1']);
    await assertSucceeds(getDoc(doc(as('director2'), path)));
    await assertFails(getDoc(doc(as('principal1'), path)));
    await assertFails(getDoc(doc(as('deputy1'), path)));
  });
});
