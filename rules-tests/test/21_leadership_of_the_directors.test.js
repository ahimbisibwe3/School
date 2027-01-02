'use strict';

const path = require('path');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
  deleteField,
} = require('firebase/firestore');
const {
  env,
  reinstate,
  as,
} = require('./_helpers');

describe('leadership of the Directors', () => {
  const stamp = (by, extra) => ({ ...extra, updatedBy: by, updatedAt: serverTimestamp() });
  const rosterPath = 'director_roster/current';
  const seed = (uids = ['director1', 'director2', 'director3']) =>
    env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, rosterPath), { uids });
      await setDoc(doc(db, 'staff/director3'), {
        name: 'Director3', email: 'director3@example.com', role: 'director', status: 'active', leading: false,
      });
    });

  describe('handover', () => {
    const handover = (to = 'director2', by = 'director1') => {
      const db = as(by);
      const batch = writeBatch(db);
      batch.update(doc(db, `staff/${by}`), stamp(by, { leading: false, handedTo: to }));
      batch.update(doc(db, `staff/${to}`), stamp(by, { leading: true }));
      return batch.commit();
    };

    it('the Leading Director passes leading to another active Director', async () => {
      await seed();
      await assertSucceeds(handover());
      // The new leader can now do leader-only work; the old one cannot.
      await assertSucceeds(updateDoc(doc(as('director2'), 'staff/principal1'), stamp('director2', { status: 'suspended', suspendedRank: 3 })));
      await assertFails(updateDoc(doc(as('director1'), 'staff/principal1'), stamp('director1', { status: 'active' })));
    });

    it('there is never no leader or two leaders', async () => {
      await seed();
      await assertFails(updateDoc(doc(as('director1'), 'staff/director1'), stamp('director1', { leading: false, handedTo: 'director2' })));
      await assertFails(updateDoc(doc(as('director1'), 'staff/director2'), stamp('director1', { leading: true })));
      const db = as('director1');
      const both = writeBatch(db);
      both.update(doc(db, 'staff/director2'), stamp('director1', { leading: true }));
      both.update(doc(db, 'staff/director3'), stamp('director1', { leading: true }));
      await assertFails(both.commit());
    });

    it('the named Director is the one who takes over', async () => {
      await seed();
      const db = as('director1');
      const batch = writeBatch(db);
      batch.update(doc(db, 'staff/director1'), stamp('director1', { leading: false, handedTo: 'director2' }));
      batch.update(doc(db, 'staff/director3'), stamp('director1', { leading: true }));
      await assertFails(batch.commit());
    });

    it('only an active Director can take over', async () => {
      await seed();
      await assertFails(handover('principal1'));
      await assertFails(handover('registrar1'));
      await env.withSecurityRulesDisabled(async (ctx) => {
        await updateDoc(doc(ctx.firestore(), 'staff/director2'), { status: 'suspended' });
      });
      await assertFails(handover('director2'));
    });

    it('a Director who is not leading cannot hand anything over', async () => {
      await seed();
      await assertFails(handover('director3', 'director2'));
    });
  });

  describe('replacing a lost Leading Director', () => {
    const path = 'leader_replacements/r1';
    const proposal = (extra = {}) => ({
      leaderUid: 'director1',
      candidateUid: 'director2',
      note: 'Account lost',
      approvals: ['director2'],
      state: 'open',
      createdBy: 'director2',
      createdAt: serverTimestamp(),
      ...extra,
    });
    const seedProposal = async (approvals) => {
      await seed();
      await env.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), path), proposal({ approvals, createdAt: new Date() }));
      });
    };
    const execute = (by = 'director2', candidate = 'director2') => {
      const db = as(by);
      const batch = writeBatch(db);
      batch.update(doc(db, 'staff/director1'), stamp(by, { leading: false, replacementProposal: 'r1' }));
      batch.update(doc(db, `staff/${candidate}`), stamp(by, { leading: true, replacementProposal: 'r1' }));
      batch.update(doc(db, path), { state: 'executed', closedAt: serverTimestamp() });
      return batch.commit();
    };

    it('another Director proposes; the leader and outsiders cannot', async () => {
      await seed();
      await assertSucceeds(setDoc(doc(as('director2'), path), proposal()));
      await assertFails(setDoc(doc(as('director1'), 'leader_replacements/r2'), proposal({ createdBy: 'director1', approvals: ['director1'] })));
      await assertFails(setDoc(doc(as('principal1'), 'leader_replacements/r3'), proposal({ createdBy: 'principal1', approvals: ['principal1'] })));
    });

    it('a proposal must name an active non-leading Director and cannot pre-fill approvals', async () => {
      await seed();
      await assertFails(setDoc(doc(as('director2'), path), proposal({ candidateUid: 'director1' })));
      await assertFails(setDoc(doc(as('director2'), path), proposal({ candidateUid: 'principal1' })));
      await assertFails(setDoc(doc(as('director2'), path), proposal({ approvals: ['director2', 'director3'] })));
      await assertFails(setDoc(doc(as('director2'), path), proposal({ leaderUid: 'director3' })));
    });

    it('a Director adds only their own approval, and the old leader cannot approve', async () => {
      await seedProposal(['director2']);
      await assertFails(updateDoc(doc(as('director2'), path), { approvals: ['director2', 'director3'] }));
      await assertFails(updateDoc(doc(as('director1'), path), { approvals: ['director2', 'director1'] }));
      await assertSucceeds(updateDoc(doc(as('director3'), path), { approvals: ['director2', 'director3'] }));
    });

    it('it needs every Director except the old leader', async () => {
      await seedProposal(['director2']);
      await assertFails(execute());
      await seedProposal(['director2', 'director3']);
      await assertSucceeds(execute());
      await assertSucceeds(updateDoc(doc(as('director2'), 'staff/principal1'), stamp('director2', { status: 'suspended', suspendedRank: 3 })));
    });

    it('only the named candidate becomes the leader, and not by the old leader', async () => {
      await seedProposal(['director2', 'director3']);
      await assertFails(execute('director3', 'director3'));
      await assertFails(execute('director1'));
    });

    it('the leader record cannot be changed without an executed proposal', async () => {
      await seedProposal(['director2', 'director3']);
      await assertFails(updateDoc(doc(as('director2'), 'staff/director1'), stamp('director2', { leading: false, replacementProposal: 'r1' })));
      await assertFails(updateDoc(doc(as('director2'), 'staff/director2'), stamp('director2', { leading: true, replacementProposal: 'r1' })));
    });

    it('the old leader or the proposer can cancel; nobody else', async () => {
      await seedProposal(['director2']);
      await assertFails(updateDoc(doc(as('director3'), path), { state: 'cancelled', closedAt: serverTimestamp() }));
      await assertSucceeds(updateDoc(doc(as('director1'), path), { state: 'cancelled', closedAt: serverTimestamp() }));
      await assertFails(execute());
    });
  });

  describe('removing a Director', () => {
    // A Director leaves only through a proposal every other Director approved.
    const remove = async (
      uid = 'director2',
      by = 'director1',
      rosterUids = ['director1', 'director3'],
      approvals = ['director1', 'director3'],
    ) => {
      await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'staff_terminations/t1'), {
        staffUid: uid, role: 'director', reason: 'resigned', note: '', approvals,
        state: 'open', createdBy: 'director1', createdAt: new Date(),
      }));
      const db = as(by);
      const batch = writeBatch(db);
      batch.update(doc(db, `staff/${uid}`), stamp(by, {
        status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: by, terminationReason: 'resigned',
        terminationProposal: 't1',
      }));
      batch.update(doc(db, 'staff_terminations/t1'), { state: 'executed', closedAt: serverTimestamp() });
      batch.update(doc(db, rosterPath), { uids: rosterUids });
      return batch.commit();
    };

    it('a Director cannot be removed until every other Director has approved', async () => {
      await seed();
      await assertFails(remove('director2', 'director1', ['director1', 'director3'], ['director1']));
      await assertFails(remove('director2', 'director1', ['director1', 'director3'], ['director3']));
    });

    it('the Director being removed is not needed for the approval', async () => {
      await seed();
      await assertSucceeds(remove('director2', 'director1', ['director1', 'director3'], ['director1', 'director3']));
    });

    it('the Leading Director removes a Director and they leave the roster', async () => {
      await seed();
      await assertSucceeds(remove());
      // A removed Director has no powers left.
      await assertFails(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'principal'))));
    });

    it('the record and the roster change together', async () => {
      await seed();
      await assertFails(updateDoc(doc(as('director1'), 'staff/director2'), stamp('director1', {
        status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'director1', terminationReason: 'resigned',
      })));
      await assertFails(updateDoc(doc(as('director1'), rosterPath), { uids: ['director1', 'director3'] }));
      await assertFails(remove('director2', 'director1', ['director1', 'director2']));
    });

    it('nobody else removes a Director, and the leader cannot remove themselves', async () => {
      await seed();
      await assertFails(remove('director3', 'director2', ['director1', 'director2']));
      await assertFails(remove('director1', 'director1', ['director2', 'director3']));
      const p = as('principal1');
      await assertFails(updateDoc(doc(p, 'staff/director2'), stamp('principal1', {
        status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'principal1', terminationReason: 'resigned',
      })));
      await assertFails(deleteDoc(doc(p, 'staff/director2')));
    });

    it('one Director at a time, and the removed Director must be a Director', async () => {
      await seed();
      await assertFails(remove('director2', 'director1', ['director1']));
      await assertFails(remove('director2', 'director1', ['director3']));
    });

    it('a removed Director cannot be put back on the roster', async () => {
      await seed();
      await assertSucceeds(remove());
      await assertFails(updateDoc(doc(as('director1'), rosterPath), { uids: ['director1', 'director3', 'director2'] }));
    });

    const reinstate = (by = 'director1', extra = {}, rosterUids = ['director1', 'director3', 'director2']) => {
      const db = as(by);
      const batch = writeBatch(db);
      batch.update(doc(db, 'staff/director2'), stamp(by, {
        status: 'active', reinstatedAt: serverTimestamp(), reinstatedBy: by,
        terminatedAt: deleteField(), terminatedBy: deleteField(), terminationReason: deleteField(),
        ...extra,
      }));
      if (rosterUids) batch.update(doc(db, rosterPath), { uids: rosterUids });
      return batch.commit();
    };

    it('the Leading Director brings a removed Director back', async () => {
      await seed();
      await assertSucceeds(remove());
      await assertSucceeds(reinstate());
      await assertSucceeds(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'principal'))));
    });

    it('only the leader brings them back, onto the roster and not leading', async () => {
      await seed();
      await assertSucceeds(remove());
      await assertFails(reinstate('director3'));
      await assertFails(reinstate('principal1'));
      await assertFails(reinstate('director2'));
      await assertFails(reinstate('director1', {}, null));
      await assertFails(reinstate('director1', { leading: true }));
    });

    it('a removed Director no longer counts for approvals', async () => {
      await seed();
      await assertSucceeds(remove());
      const db = as('director1');
      await assertSucceeds(setDoc(doc(db, 'principal_terminations/p1'), {
        principalUid: 'principal1', replacementName: 'New Principal', replacementEmail: 'next@example.com',
        reason: 'resigned', note: '', approvals: ['director1'], state: 'open',
        createdBy: 'director1', createdAt: serverTimestamp(),
      }));
      await assertSucceeds(updateDoc(doc(as('director3'), 'principal_terminations/p1'), { approvals: ['director1', 'director3'] }));
      const batch = writeBatch(db);
      batch.update(doc(db, 'staff/principal1'), stamp('director1', {
        status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: 'director1',
        terminationReason: 'resigned', terminationProposal: 'p1',
      }));
      batch.set(doc(db, 'staff/next1'), {
        name: 'New Principal', email: 'next@example.com', role: 'principal', status: 'active',
        createdAt: serverTimestamp(), createdBy: 'director1',
      });
      batch.update(doc(db, 'principal_terminations/p1'), { state: 'executed', closedAt: serverTimestamp(), newPrincipalUid: 'next1' });
      await assertSucceeds(batch.commit());
    });
  });
});
