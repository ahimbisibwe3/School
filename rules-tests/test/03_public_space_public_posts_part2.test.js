'use strict';
const path = require('path');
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
  Timestamp,
} = require('firebase/firestore');

const {
  env,
  newPost,
  as,
  anon,
  student,
} = require('./_helpers');

describe('public space (public_posts)', () => {
  const published = (db) =>
    query(collection(db, 'public_posts'), where('status', '==', 'published'));
  it('an author can withdraw their own post but not publish it or edit it', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'public_posts/pend1'), { status: 'archived' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pend1'), { status: 'published' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1'), { title: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor3'), 'public_posts/pub1'), { status: 'archived' }));
  });
  it('nobody erases a post: it is hidden, never deleted', async () => {
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'tutor1']) {
      await assertFails(deleteDoc(doc(as(uid), 'public_posts/pub1')));
    }
    await assertFails(deleteDoc(doc(anon(), 'public_posts/pend1')));
  });
});
