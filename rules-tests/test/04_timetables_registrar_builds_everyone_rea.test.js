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
  newTimetable,
  ttEdit,
  as,
  anon,
} = require('./_helpers');

describe('timetables (Registrar builds, everyone reads published)', () => {
  const publishedQuery = (db) =>
    query(collection(db, 'timetables'), where('status', '==', 'published'));

  it('anyone can read a published timetable, signed in or not', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'timetables/tt_pub')));
    await assertSucceeds(getDocs(publishedQuery(anon())));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'timetables/tt_pub')));
  });

  it('drafts are hidden from the public, tutors and the bursar', async () => {
    await assertFails(getDoc(doc(anon(), 'timetables/tt_draft')));
    await assertFails(getDocs(collection(anon(), 'timetables')));
    await assertFails(getDoc(doc(as('tutor1'), 'timetables/tt_draft')));
    await assertFails(getDoc(doc(as('bursar1'), 'timetables/tt_draft')));
  });

  it('the registrar, principal and deputy can read drafts', async () => {
    await assertSucceeds(getDoc(doc(as('registrar1'), 'timetables/tt_draft')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'timetables/tt_draft')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'timetables/tt_draft')));
    await assertSucceeds(getDocs(collection(as('registrar1'), 'timetables')));
  });

  it('only the registrar can create a timetable', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'timetables/new1'), newTimetable('registrar1')));
    await assertFails(setDoc(doc(as('principal1'), 'timetables/new2'), newTimetable('principal1')));
    await assertFails(setDoc(doc(as('deputy1'), 'timetables/new3'), newTimetable('deputy1')));
    await assertFails(setDoc(doc(as('bursar1'), 'timetables/new4'), newTimetable('bursar1')));
    await assertFails(setDoc(doc(as('tutor1'), 'timetables/new5'), newTimetable('tutor1')));
    await assertFails(setDoc(doc(as('registrar2'), 'timetables/new6'), newTimetable('registrar2')));
    await assertFails(setDoc(doc(anon(), 'timetables/new7'), newTimetable('registrar1')));
  });

  it('a timetable must be well-formed', async () => {
    const db = as('registrar1');
    const bad = (extra) => setDoc(doc(db, 'timetables/bad'), newTimetable('registrar1', extra));
    await assertFails(bad({ title: 'Hi' }));
    await assertFails(bad({ type: 'weird' }));
    await assertFails(bad({ audience: 'nobody' }));
    await assertFails(bad({ rows: 0 }));
    await assertFails(bad({ rows: 61 }));
    await assertFails(bad({ cols: 21, colWidths: new Array(21).fill(100) }));
    await assertFails(bad({ colWidths: [120] }));
    await assertFails(bad({ extra: 1 }));
    await assertFails(bad({ createdBy: 'someone-else' }));
    await assertFails(bad({ createdAt: new Date(0) }));
    await assertFails(bad({ footnotes: new Array(13).fill('x') }));
    await assertSucceeds(bad({ subtitle: 'Year 1', academicYear: '2026/27', programType: 'certificateNursing', year: 1, semester: 2 }));
  });

  it('the registrar can edit, publish and delete; nobody else can', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'timetables/tt_draft'), ttEdit('registrar1')));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'timetables/tt_draft'), ttEdit('registrar1', { status: 'published', publishedAt: serverTimestamp() })));
    await assertFails(updateDoc(doc(as('principal1'), 'timetables/tt_pub'), ttEdit('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'timetables/tt_pub'), ttEdit('deputy1')));
    await assertFails(updateDoc(doc(as('registrar2'), 'timetables/tt_pub'), ttEdit('registrar2')));
    await assertFails(updateDoc(doc(as('tutor1'), 'timetables/tt_pub'), ttEdit('tutor1')));
    await assertFails(updateDoc(doc(anon(), 'timetables/tt_pub'), ttEdit('registrar1')));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'timetables/tt_draft')));
    await assertFails(deleteDoc(doc(as('principal1'), 'timetables/tt_pub')));
    await assertFails(deleteDoc(doc(anon(), 'timetables/tt_pub')));
  });

  it('edits cannot rewrite who created it or when, or spoof the editor', async () => {
    const db = as('registrar1');
    await assertFails(updateDoc(doc(db, 'timetables/tt_pub'), ttEdit('registrar1', { createdBy: 'principal1' })));
    await assertFails(updateDoc(doc(db, 'timetables/tt_pub'), ttEdit('principal1')));
    await assertFails(updateDoc(doc(db, 'timetables/tt_pub'), ttEdit('registrar1', { updatedAt: new Date(0) })));
    await assertFails(updateDoc(doc(db, 'timetables/tt_pub'), ttEdit('registrar1', { rows: 99 })));
  });
});

// ---------------------------------------------------------------------
// First-run Principal setup. The seed above models a school that already
// has its Principal (system/setup exists); these tests remove the marker
// to model a brand-new, empty school.
// ---------------------------------------------------------------------
describe('first-run Principal setup', () => {
  const principalRecord = (uid) => ({
    name: 'Grace Namuli',
    email: 'grace@example.com',
    role: 'principal',
    status: 'active',
    createdAt: serverTimestamp(),
    createdBy: uid,
  });
  const marker = (uid) => ({ principalUid: uid, createdAt: serverTimestamp() });

  const freshSchool = () =>
    env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'system/setup'));
    });

  const register = (uid, record = principalRecord(uid), mark = marker(uid)) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'system/setup'), mark);
    batch.set(doc(db, 'staff/' + uid), record);
    return batch.commit();
  };

  it('anyone can read the setup marker but nobody can list or list-read system', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'system/setup')));
    await assertFails(getDocs(collection(anon(), 'system')));
    await assertFails(getDoc(doc(anon(), 'system/other')));
  });

  it('nobody can register as the first Principal; a Director sets the school up', async () => {
    await freshSchool();
    await assertFails(register('newprincipal'));
    await assertFails(setDoc(doc(as('newprincipal'), 'staff/newprincipal'), principalRecord('newprincipal')));
  });

  it('the marker cannot be edited or deleted, even by the Principal', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'system/setup'), { principalUid: 'principal1' }));
    await assertFails(deleteDoc(doc(as('principal1'), 'system/setup')));
    await assertFails(setDoc(doc(as('principal1'), 'system/setup'), marker('principal1')));
  });

  it('tutors cannot register until the school has been set up', async () => {
    const tutorDoc = { name: 'New Tutor', email: 'nt@example.com', status: 'pending' };
    await freshSchool();
    await assertFails(setDoc(doc(as('newtutor'), 'tutors/newtutor'), tutorDoc));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'system/setup'), { principalUid: 'p', createdAt: new Date() });
    });
    await assertSucceeds(setDoc(doc(as('newtutor'), 'tutors/newtutor'), tutorDoc));
  });

  it('a tutor registers with a phone; a phone that is not a string of 15 characters or fewer is refused', async () => {
    const tutorDoc = { name: 'New Tutor', email: 'nt@example.com', status: 'pending' };
    await assertSucceeds(setDoc(doc(as('newtutor'), 'tutors/newtutor'), { ...tutorDoc, phone: '0700000000' }));
    await assertFails(setDoc(doc(as('newtutor2'), 'tutors/newtutor2'), { ...tutorDoc, phone: 700000000 }));
    await assertFails(setDoc(doc(as('newtutor3'), 'tutors/newtutor3'), { ...tutorDoc, phone: '0'.repeat(16) }));
  });
});

describe('staff details edit', () => {
  const details = (uid, fields) => ({
    ...fields,
    updatedAt: serverTimestamp(),
    updatedBy: uid,
  });

  it('the principal can edit a registrar\'s name', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'New Name' })));
  });

  it('the deputy principal can edit a bursar\'s name', async () => {
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'staff/bursar1'), details('deputy1', { name: 'Better Name' })));
  });

  it('a custom-position staff member\'s position title can be changed', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/askari1'), details('principal1', { name: 'Askari One', position: 'Gate Officer' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/askari1'), details('principal1', { position: 'X' })));
  });

  it('a built-in role cannot be given a position title', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', position: 'Boss' })));
  });

  it('email, role and status cannot change in an edit', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', email: 'other@example.com' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', role: 'principal' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', status: 'suspended' })));
  });

  it('the name must be 2 to 100 characters', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'A' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'x'.repeat(101) })));
  });

  it('updatedBy must be the caller and updatedAt must be the server time', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), { name: 'Reg', updatedAt: serverTimestamp(), updatedBy: 'someoneelse' }));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), { name: 'Reg', updatedAt: new Date(Date.now() - 60000), updatedBy: 'principal1' }));
  });

  it('anyone on the staff adds or corrects their own phone, and only that', async () => {
    const own = (uid, fields) => details(uid, fields);
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'staff/registrar1'), own('registrar1', { phone: '0700000001' })));
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/principal1'), own('principal1', { phone: '0700000002' })));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'staff/deputy1'), own('deputy1', { phone: '0700000003' })));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/director1'), own('director1', { phone: '0700000004' })));
    await assertSucceeds(updateDoc(doc(as('askari1'), 'staff/askari1'), own('askari1', { phone: '0700000005' })));
  });

  it('a phone edit changes nothing else and nobody edits another person\'s phone', async () => {
    // Own record: no other field may ride along.
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', name: 'Renamed' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', role: 'principal' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', status: 'active', email: 'x@example.com' })));
    // Someone else's record, even by the Principal.
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { phone: '0700000001' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/bursar1'), details('registrar1', { phone: '0700000001' })));
    await assertFails(updateDoc(doc(as('tutor1'), 'staff/registrar1'), details('tutor1', { phone: '0700000001' })));
  });

  it('a phone must be a string of 5 to 15 characters, stamped by the caller and the server', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '123' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0'.repeat(16) })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: 700000001 })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), { phone: '0700000001', updatedAt: serverTimestamp(), updatedBy: 'someoneelse' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), { phone: '0700000001', updatedAt: new Date(Date.now() - 60000), updatedBy: 'registrar1' }));
  });

  it('suspended staff cannot change their phone', async () => {
    await assertFails(updateDoc(doc(as('registrar2'), 'staff/registrar2'), details('registrar2', { phone: '0700000001' })));
  });

  it('nobody edits the principal\'s record, and nobody edits their own', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/principal1'), details('principal1', { name: 'Me' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/principal1'), details('deputy1', { name: 'Hacked' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy1'), details('deputy1', { name: 'Me' })));
  });

  it('only the principal can edit the deputy principal\'s record', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/deputy1'), details('principal1', { name: 'Deputy Renamed' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy2'), details('deputy1', { name: 'Other Deputy' })));
  });

  it('registrars, bursars, tutors and strangers cannot edit staff', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/bursar1'), details('registrar1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(as('bursar1'), 'staff/registrar1'), details('bursar1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(as('tutor1'), 'staff/registrar1'), details('tutor1', { name: 'Nope' })));
    await assertFails(updateDoc(doc(anon(), 'staff/registrar1'), { name: 'Nope' }));
  });
});
