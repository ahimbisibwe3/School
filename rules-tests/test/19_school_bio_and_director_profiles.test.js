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

describe('school bio and Director profiles', () => {
  const code = (value, verified = false) => ({ label: 'Code', value, verified });
  const bio = (by, extra = {}) => ({
    name: 'configsch',
    motto: 'We serve for better health',
    address: 'configsch',
    phone: '0700000000',
    email: 'school@example.com',
    yearFounded: 2005,
    codes: { moes: code('ME/VOC/071', true), unmc: code(''), uhpab: code('U001') },
    updatedAt: serverTimestamp(),
    updatedBy: by,
    ...extra,
  });
  const profile = (extra = {}) => ({
    phone: '0700000000', address: 'Kampala', updatedAt: serverTimestamp(), ...extra,
  });

  it('the Leading Director writes the school bio and anyone can read it', async () => {
    await assertSucceeds(setDoc(doc(as('director1'), 'school/bio'), bio('director1')));
    await assertSucceeds(getDoc(doc(anon(), 'school/bio')));
  });

  it('nobody else can write the school bio', async () => {
    for (const who of ['director2', 'director3', 'principal1', 'registrar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(who), 'school/bio'), bio(who)));
    }
    await assertFails(setDoc(doc(anon(), 'school/bio'), bio('anon')));
  });

  it('a bad bio is refused, including a blank code marked verified', async () => {
    const db = as('director1');
    const bad = [
      { codes: { moes: code('', true), unmc: code(''), uhpab: code('') } },
      { codes: { moes: code('a') } },
      { yearFounded: '2005' },
      { extra: 1 },
      { updatedBy: 'someoneelse' },
    ];
    for (const extra of bad) {
      await assertFails(setDoc(doc(db, 'school/bio'), bio('director1', extra)));
    }
  });

  it('a Director writes only their own profile; others cannot read it', async () => {
    await assertSucceeds(setDoc(doc(as('director2'), 'director_profiles/director2'), profile()));
    await assertSucceeds(getDoc(doc(as('director1'), 'director_profiles/director2')));
    await assertFails(setDoc(doc(as('director1'), 'director_profiles/director2'), profile()));
    await assertFails(setDoc(doc(as('principal1'), 'director_profiles/principal1'), profile()));
    await assertFails(getDoc(doc(as('principal1'), 'director_profiles/director2')));
    await assertFails(setDoc(doc(as('director2'), 'director_profiles/director2'), profile({ extra: 1 })));
  });

  it('a Director corrects their own name only, and can look up the Principal', async () => {
    const stamp = { updatedAt: serverTimestamp(), updatedBy: 'director2' };
    await assertSucceeds(updateDoc(doc(as('director2'), 'staff/director2'), { name: 'New Name', ...stamp }));
    await assertFails(updateDoc(doc(as('director2'), 'staff/director2'), { name: 'New Name', leading: true, ...stamp }));
    await assertSucceeds(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'principal'))));
  });
});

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
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/principal1'), stamp('director1', { status: 'suspended' })));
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
