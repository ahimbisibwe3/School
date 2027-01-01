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
  describe('the Deputy\'s posts', () => {
    const post = (status) => setDoc(doc(as('deputy1'), `public_posts/dp-${status}`),
      newPost('deputy1', 'Deputy', 'deputyPrincipal', status));

    it('go live at once and cannot be saved pending', async () => {
      await assertSucceeds(post('published'));
      await assertFails(post('pending'));
    });

    it('are never held back: a leftover Principal switch set to off changes nothing', async () => {
      await switches({ principal: false });
      await assertSucceeds(post('published'));
      await assertFails(post('pending'));
    });

    it('do not change how anyone else posts', async () => {
      await switches({ principal: false });
      await assertSucceeds(setDoc(doc(as('principal1'), 'public_posts/pr1'),
        newPost('principal1', 'Principal', 'principal', 'published')));
      await assertSucceeds(setDoc(doc(as('registrar1'), 'public_posts/rg1'),
        newPost('registrar1', 'Registrar', 'registrar', 'published')));
      await assertFails(setDoc(doc(as('registrar1'), 'public_posts/rg2'),
        newPost('registrar1', 'Registrar', 'registrar', 'pending')));
    });
  });
});
