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
  const publishedQuery = (db, audiences = ['everyone']) =>
    query(collection(db, 'timetables'), where('status', '==', 'published'),
      where('audience', 'in', audiences));

  const seed = (id, audience) => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `timetables/${id}`),
      { status: 'published', audience }));

  it('staff and student timetables are not public', async () => {
    await seed('tt_staff', 'staff');
    await seed('tt_students', 'students');
    await assertFails(getDoc(doc(anon(), 'timetables/tt_staff')));
    await assertFails(getDoc(doc(anon(), 'timetables/tt_students')));
    await assertFails(getDocs(publishedQuery(anon(), ['everyone', 'staff'])));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'timetables/tt_staff')));
    await assertSucceeds(getDocs(publishedQuery(as('tutor1'), ['everyone', 'students', 'staff'])));
    await assertFails(getDoc(doc(as('registrar2'), 'timetables/tt_staff')));
  });

  it('anyone can read a published public timetable, signed in or not', async () => {
    await seed('tt_pub', 'everyone');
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
