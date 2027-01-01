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
  writeBatch,
  query,
  where,
} = require('firebase/firestore');
const {
  env,
  newPost,
  as,
} = require('./_helpers');

describe('Directors (the school owners)', () => {
  const directorRecord = (uid, extra = {}) => ({
    name: 'Mary Owner',
    email: 'mary@example.com',
    role: 'director',
    leading: true,
    status: 'active',
    createdAt: serverTimestamp(),
    createdBy: uid,
    ...extra,
  });
  const freshSchool = () =>
    env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'system/setup'));
    });
  const registerDirector = (uid, record = directorRecord(uid), mark = { directorUid: uid, createdAt: serverTimestamp() }) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'system/setup'), mark);
    batch.set(doc(db, 'staff/' + uid), record);
    return batch.commit();
  };
  const invite = (role, extra = {}) => ({
    name: 'Invited Person',
    email: 'invited@example.com',
    role,
    status: 'active',
    createdAt: serverTimestamp(),
    createdBy: 'director1',
    ...extra,
  });

  describe('first-run Director setup', () => {
    it('on a fresh school, a new user registers as Leading Director in one batch', async () => {
      await freshSchool();
      await assertSucceeds(registerDirector('newdirector'));
    });

    it('the marker alone, or the Director record alone, is refused', async () => {
      await freshSchool();
      await assertFails(setDoc(doc(as('nd'), 'system/setup'), { directorUid: 'nd', createdAt: serverTimestamp() }));
      await assertFails(setDoc(doc(as('nd'), 'staff/nd'), directorRecord('nd')));
    });

    it('the first Director must be the Leading Director, active, with clean fields', async () => {
      await freshSchool();
      await assertFails(registerDirector('u1', directorRecord('u1', { leading: false })));
      await assertFails(registerDirector('u2', directorRecord('u2', { status: 'suspended' })));
      await assertFails(registerDirector('u3', directorRecord('u3', { role: 'principal' })));
      await assertFails(registerDirector('u4', directorRecord('u4', { position: 'Boss' })));
      await assertFails(registerDirector('u5', directorRecord('u5', { createdBy: 'someoneelse' })));
    });

    it('cannot register for someone else, or name someone else in the marker', async () => {
      await freshSchool();
      const db = as('attacker');
      const batch = writeBatch(db);
      batch.set(doc(db, 'system/setup'), { directorUid: 'victim', createdAt: serverTimestamp() });
      batch.set(doc(db, 'staff/victim'), directorRecord('victim'));
      await assertFails(batch.commit());
      await assertFails(registerDirector('attacker', directorRecord('attacker'), { directorUid: 'other', createdAt: serverTimestamp() }));
    });

    it('a marker naming both a Principal and a Director is refused', async () => {
      await freshSchool();
      await assertFails(registerDirector('both', directorRecord('both'), { directorUid: 'both', principalUid: 'both', createdAt: serverTimestamp() }));
    });

    it('once the school is set up, nobody can register as a Director', async () => {
      await assertFails(registerDirector('latecomer'));
      await assertFails(setDoc(doc(as('latecomer'), 'staff/latecomer'), directorRecord('latecomer')));
    });
  });

  describe('who creates Directors and the Principal', () => {
    it('the Leading Director adds another Director (never leading)', async () => {
      await env.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'director_roster/current'), { uids: ['director1', 'director2'] });
      });
      // Without joining the roster the record is refused.
      await assertFails(setDoc(doc(as('director1'), 'staff/newdirector'), invite('director', { leading: false })));
      const db = as('director1');
      const batch = writeBatch(db);
      batch.set(doc(db, 'staff/newdirector'), invite('director', { leading: false }));
      batch.update(doc(db, 'director_roster/current'), { uids: ['director1', 'director2', 'newdirector'] });
      await assertSucceeds(batch.commit());
    });

    it('the Leading Director cannot create a second Leading Director', async () => {
      await assertFails(setDoc(doc(as('director1'), 'staff/d9'), invite('director', { leading: true })));
      await assertFails(setDoc(doc(as('director1'), 'staff/d9'), invite('director')));
    });

    it('the Leading Director invites the Principal', async () => {
      await assertSucceeds(setDoc(doc(as('director1'), 'staff/newprincipal'), invite('principal')));
      await assertFails(setDoc(doc(as('director1'), 'staff/p9'), invite('principal', { leading: false })));
    });

    it('the Leading Director invites the Deputy, never leading; others cannot', async () => {
      await assertSucceeds(setDoc(doc(as('director1'), 'staff/newdeputy'), invite('deputyPrincipal')));
      await assertFails(setDoc(doc(as('director1'), 'staff/dep8'), invite('deputyPrincipal', { leading: false })));
      await assertFails(setDoc(doc(as('director2'), 'staff/dep9'), invite('deputyPrincipal', { createdBy: 'director2' })));
      await assertFails(setDoc(doc(as('principal1'), 'staff/dep9'), invite('deputyPrincipal', { createdBy: 'principal1' })));
      await assertFails(setDoc(doc(as('deputy1'), 'staff/dep9'), invite('deputyPrincipal', { createdBy: 'deputy1' })));
    });

    it('Directors can read the Deputy', async () => {
      await assertSucceeds(getDoc(doc(as('director2'), 'staff/deputy1')));
      await assertSucceeds(getDoc(doc(as('director1'), 'staff/deputy1')));
    });

    it('the Leading Director cannot create other roles or add stray fields', async () => {
      await assertFails(setDoc(doc(as('director1'), 'staff/r9'), invite('registrar')));
      await assertFails(setDoc(doc(as('director1'), 'staff/x9'), invite('director', { leading: false, extra: 1 })));
      await assertFails(setDoc(doc(as('director1'), 'staff/s9'), invite('director', { leading: false, status: 'suspended' })));
      await assertFails(setDoc(doc(as('director1'), 'staff/t9'), invite('director', { leading: false, createdBy: 'someoneelse' })));
    });

    it('another Director, the Principal, the Deputy and others cannot create a Director', async () => {
      const mk = (by) => invite('director', { leading: false, createdBy: by });
      await assertFails(setDoc(doc(as('director2'), 'staff/d9'), mk('director2')));
      await assertFails(setDoc(doc(as('director3'), 'staff/d9'), mk('director3')));
      await assertFails(setDoc(doc(as('principal1'), 'staff/d9'), mk('principal1')));
      await assertFails(setDoc(doc(as('deputy1'), 'staff/d9'), mk('deputy1')));
      await assertFails(setDoc(doc(as('registrar1'), 'staff/d9'), mk('registrar1')));
      await assertFails(setDoc(doc(as('tutor1'), 'staff/d9'), mk('tutor1')));
    });

    it('only the Leading Director invites a Principal; the Principal cannot create one', async () => {
      await assertFails(setDoc(doc(as('director2'), 'staff/p9'), invite('principal', { createdBy: 'director2' })));
      await assertFails(setDoc(doc(as('principal1'), 'staff/p9'), invite('principal', { createdBy: 'principal1' })));
    });

    it('a suspended Leading Director cannot create anyone', async () => {
      await env.withSecurityRulesDisabled(async (ctx) => {
        await updateDoc(doc(ctx.firestore(), 'staff/director1'), { status: 'suspended' });
      });
      await assertFails(setDoc(doc(as('director1'), 'staff/d9'), invite('director', { leading: false })));
    });
  });

  describe('Directors are out of everyone else\'s reach', () => {
    const stamp = (by, extra) => ({ ...extra, updatedBy: by, updatedAt: serverTimestamp() });

    it('the Principal and the Deputy cannot suspend, terminate, edit or delete a Director', async () => {
      for (const who of ['principal1', 'deputy1']) {
        await assertFails(updateDoc(doc(as(who), 'staff/director2'), stamp(who, { status: 'suspended' })));
        await assertFails(updateDoc(doc(as(who), 'staff/director2'), stamp(who, { name: 'Renamed Director' })));
        await assertFails(deleteDoc(doc(as(who), 'staff/director3')));
      }
    });

    it('a Director cannot edit or delete another Director or the Principal', async () => {
      await assertFails(updateDoc(doc(as('director1'), 'staff/director2'), stamp('director1', { status: 'suspended' })));
      await assertFails(updateDoc(doc(as('director2'), 'staff/principal1'), stamp('director2', { status: 'suspended' })));
      await assertFails(updateDoc(doc(as('director2'), 'staff/director1'), stamp('director2', { leading: false })));
      await assertFails(deleteDoc(doc(as('director1'), 'staff/director3')));
    });

    it('nobody can make themselves Leading Director', async () => {
      await assertFails(updateDoc(doc(as('director2'), 'staff/director2'), stamp('director2', { leading: true })));
    });
  });

  describe('what a Director can read', () => {
    it('reads own record, other Directors and the Principal', async () => {
      await assertSucceeds(getDoc(doc(as('director2'), 'staff/director2')));
      await assertSucceeds(getDoc(doc(as('director2'), 'staff/director1')));
      await assertSucceeds(getDoc(doc(as('director2'), 'staff/principal1')));
    });

    it('lists the Directors and all other staff', async () => {
      await assertSucceeds(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'director'))));
      await assertSucceeds(getDocs(collection(as('director2'), 'staff')));
      await assertSucceeds(getDocs(query(collection(as('director2'), 'staff'), where('role', '==', 'registrar'))));
    });

    it('reads the Deputy, the Registrar and other staff records', async () => {
      await assertSucceeds(getDoc(doc(as('director1'), 'staff/deputy1')));
      await assertSucceeds(getDoc(doc(as('director1'), 'staff/registrar1')));
    });

    it('a suspended Director reads only their own record', async () => {
      await assertSucceeds(getDoc(doc(as('director3'), 'staff/director3')));
      await assertFails(getDoc(doc(as('director3'), 'staff/director1')));
      await assertFails(getDocs(query(collection(as('director3'), 'staff'), where('role', '==', 'director'))));
    });

    it('the Principal and the Deputy still read and list all staff', async () => {
      await assertSucceeds(getDoc(doc(as('principal1'), 'staff/director1')));
      await assertSucceeds(getDocs(collection(as('principal1'), 'staff')));
      await assertSucceeds(getDocs(collection(as('deputy1'), 'staff')));
    });
  });

  describe('a Director is not day-to-day staff', () => {
    it('cannot post to the Public Space', async () => {
      await assertFails(setDoc(doc(as('director1'), 'public_posts/d1'), newPost('director1', 'Director1', 'director', 'published')));
      await assertFails(setDoc(doc(as('director1'), 'public_posts/d2'), newPost('director1', 'Director1', 'director', 'pending')));
    });

    it('cannot send a discipline report (the same report from the Principal works)', async () => {
      const report = (uid, name, role) => ({
        admissionNumber: 'ABC/1', studentName: 'Stu', date: '2026-12-01', offence: 'Late', action: '',
        reportedBy: uid, reportedByName: name, reportedByRole: role,
        createdAt: serverTimestamp(), state: 'pending', outcome: '',
        decidedBy: null, decidedAt: null,
      });
      await assertSucceeds(setDoc(doc(as('principal1'), 'discipline_reports/ok1'), report('principal1', 'Principal', 'principal')));
      await assertFails(setDoc(doc(as('director1'), 'discipline_reports/d1'), report('director1', 'Director1', 'director')));
    });
  });
});
