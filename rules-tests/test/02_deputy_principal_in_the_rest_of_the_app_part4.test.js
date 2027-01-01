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
  query,
  where,
  serverTimestamp,
} = require('firebase/firestore');

const {
  subject,
  newPost,
  as,
  anon,
  student,
} = require('./_helpers');

describe('subjects and content items need a sign-in', () => {
  it('a signed-out visitor cannot read subjects or content items', async () => {
    await assertFails(getDoc(doc(anon(), 'subjects/s1')));
    await assertFails(getDocs(collection(anon(), 'subjects')));
    await assertFails(getDocs(collection(anon(), 'content_items')));
  });

  it('the Registrar side and Principal level can read them all', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'subjects/s1')));
      await assertSucceeds(getDocs(collection(as(uid), 'subjects')));
      await assertSucceeds(getDocs(collection(as(uid), 'content_items')));
    }
  });

  it('a tutor reads their own subject by id, and only their own files, never the whole lists', async () => {
    await assertSucceeds(getDoc(doc(as('tutor1'), 'subjects/s1')));
    await assertFails(getDocs(collection(as('tutor1'), 'subjects')));
    await assertFails(getDocs(collection(as('tutor1'), 'content_items')));
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'content_items'),
      where('subjectId', '==', 's1'))));
    await assertFails(getDocs(query(collection(as('tutor1'), 'content_items'),
      where('subjectId', '==', 's2'))));
  });

  it('the Bursar side and custom staff cannot', async () => {
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'publisher1', 'director1']) {
      await assertFails(getDoc(doc(as(uid), 'subjects/s1')));
      await assertFails(getDocs(collection(as(uid), 'content_items')));
    }
  });

  it('but cannot write any of them', async () => {
    await assertFails(setDoc(doc(anon(), 'subjects/new'), subject));
    await assertFails(updateDoc(doc(anon(), 'subjects/s1'), { name: 'Hacked' }));
    await assertFails(deleteDoc(doc(anon(), 'subjects/s1')));
    await assertFails(updateDoc(doc(anon(), 'content_items/existing1'), { isArchived: true }));
    await assertFails(deleteDoc(doc(anon(), 'content_items/existing1')));
  });

  it('everything else stays closed to signed-out users', async () => {
    await assertFails(getDoc(doc(anon(), 'tutor_assignments/tutor1_s1')));
    await assertFails(getDocs(collection(anon(), 'tutors')));
    await assertFails(getDocs(collection(anon(), 'staff')));
    await assertFails(getDoc(doc(anon(), 'admins/legacy')));
  });
});
