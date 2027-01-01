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
  writeBatch,
} = require('firebase/firestore');

const {
  env,
  subject,
  newPost,
  ttBase,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 5, last batch: Trash moves and the Deputy\'s posts', () => {
  const stamp = (uid) => ({ deletedBy: uid, deletedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  // Moves [path] to Trash in one batch, as the app does.
  const trash = (uid, kind, path, snapshot) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(collection(db, 'trash')),
      { kind, label: 'Item', originalPath: path, snapshot, ...stamp(uid) });
    batch.delete(doc(db, path));
    return batch.commit();
  };
  const seed = async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'subjects/s1'), subject);
      await setDoc(doc(db, 'tutor_assignments/tutor1_s1'), { tutorId: 'tutor1', subjectId: 's1' });
      await setDoc(doc(db, 'timetables/tt_draft'), { ...ttBase('registrar1'), status: 'draft', createdBy: 'registrar1' });
    });
  };
  const things = [
    ['subject', 'subjects/s1', subject],
    ['tutor_assignment', 'tutor_assignments/tutor1_s1', { tutorId: 'tutor1', subjectId: 's1' }],
    ['timetable', 'timetables/tt_draft', { title: 'x' }],
  ];
  beforeEach(seed);
  it('an assistant moves a subject, an assignment and a timetable to Trash while Auto-verify is on', async () => {
    for (const [kind, path, snapshot] of things) {
      await assertSucceeds(trash('regasst1', kind, path, snapshot));
    }
  });
  it('with the Registrar\'s Auto-verify off, an assistant moves nothing; the Registrar still can', async () => {
    await switches({ registrar: false });
    for (const [kind, path, snapshot] of things) {
      await assertFails(trash('regasst1', kind, path, snapshot));
    }
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject));
  });
  it('an assistant still cannot read or empty Trash, and the Trash rules still hold for the move', async () => {
    await assertSucceeds(trash('regasst1', 'subject', 'subjects/s1', subject));
    await assertFails(getDocs(collection(as('regasst1'), 'trash')));
    // A move to the wrong path for its kind is refused, for an assistant too.
    await assertFails(trash('regasst1', 'timetable', 'tutor_assignments/tutor1_s1', { tutorId: 'tutor1' }));
  });
});
