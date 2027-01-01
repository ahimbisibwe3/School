'use strict';
const path = require('path');
const assert = require('assert');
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
  query,
  where,
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  newStaff,
  newPost,
  newTimetable,
  as,
  anon,
} = require('./_helpers');

describe('Registrar assistant (day-to-day work only)', () => {
  const unit = { subjectName: 'CN 111', year: 1, semester: 1, percent: 90 };
  const attendance = (uid) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'),
      { admissionNumber: 'ABC/1', units: { s1: unit }, updatedBy: uid, updatedAt: serverTimestamp() },
      { mergeFields: ['admissionNumber', 'units.s1', 'updatedBy', 'updatedAt'] });

  it('records attendance and reads coursework', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'coursework/c1')));
  });

  it('cannot do the senior Registrar\'s work', async () => {
    const db = as('regasst1');
    await assertFails(getDoc(doc(db, 'settings/documents')));
    // Deleting a subject is no longer senior-only: an assistant may while
    // Auto-verify is on (Phase 5, last batch); it still cannot read Trash.
    await assertSucceeds(deleteDoc(doc(db, 'subjects/s1')));
    await assertFails(getDocs(collection(db, 'trash')));
  });

  it('has no Bursar powers and no staff management', async () => {
    const db = as('regasst1');
    await assertFails(getDoc(doc(db, 'fee_numbers/PN12345')));
    await assertFails(getDoc(doc(db, 'student_fees/x')));
    await assertFails(getDocs(collection(db, 'staff')));
  });

  it('a suspended assistant and a member without the role get nothing', async () => {
    await assertFails(attendance('regasst2'));
    await assertFails(attendance('askari1'));
    await assertFails(attendance('publisher1'));
  });

  it('losing the role takes effect at once', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/regasst1'), { roles: [], updatedBy: 'principal1', updatedAt: serverTimestamp() }));
    await assertFails(attendance('regasst1'));
  });
});
