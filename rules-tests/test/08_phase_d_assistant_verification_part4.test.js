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
  basePost,
  as,
  anon,
} = require('./_helpers');

describe('Phase C: Public Space edit, delete, removal and log', () => {
  const old = basePost('tutor1', 'T', 'tutor');
  const versionDoc = (uid, n, extra = {}) => ({
    title: old.title, body: old.body, category: old.category,
    version: n, savedAt: serverTimestamp(), savedBy: uid, ...extra,
  });
  // The owner's edit: save the text being replaced, then update the post.
  const edit = (uid, postId, fields, { n = 1, saved = {}, skipVersion = false } = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    if (!skipVersion) batch.set(doc(db, `public_posts/${postId}/versions/${n}`), versionDoc(uid, n, saved));
    batch.update(doc(db, `public_posts/${postId}`),
      { title: 'New title', version: n + 1, editedAt: serverTimestamp(), ...fields });
    return batch.commit();
  };
  const remove = (uid, postId, extra = {}) => updateDoc(doc(as(uid), `public_posts/${postId}`), {
    status: 'removed', removedBy: uid, removedByName: 'Admin', removedAt: serverTimestamp(), ...extra,
  });
  const hide = (uid, postId) => updateDoc(doc(as(uid), `public_posts/${postId}`),
    { status: 'deleted', deletedAt: serverTimestamp() });
  it('the principal or deputy removes any post without the owner\'s approval, and notifies them', async () => {
    const db = as('principal1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'public_posts/pub1'), {
      status: 'removed', removedBy: 'principal1', removedByName: 'Admin',
      removedAt: serverTimestamp(), removedReason: 'Not suitable',
    });
    batch.set(doc(db, 'notices/rm1'), {
      toUid: 'tutor1', kind: 'post_removed', title: 'Your post was removed',
      body: 'An administrator removed your post.', fromUid: 'principal1',
      fromName: 'Admin', createdAt: serverTimestamp(), readAt: null,
      ref: { type: 'public_post', id: 'pub1' },
    });
    await assertSucceeds(batch.commit());
    await assertSucceeds(remove('deputy1', 'pend1'));
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'public_posts/pub1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'public_posts/pub1')));
  });
  it('nobody else removes a post, a removal cannot be forged or repeated, and it cannot be undone by the owner', async () => {
    for (const uid of ['tutor1', 'tutor3', 'registrar1', 'bursar1', 'askari1', 'regasst1']) {
      await assertFails(remove(uid, 'pub1'));
    }
    await assertFails(remove('principal1', 'pub1', { removedBy: 'deputy1' }));
    await assertFails(remove('principal1', 'pub1', { removedAt: new Date(0) }));
    await assertFails(remove('principal1', 'pub1', { removedReason: 'x'.repeat(301) }));
    await assertSucceeds(remove('principal1', 'pub1'));
    await assertFails(remove('deputy1', 'pub1'));
    await assertFails(hide('tutor1', 'pub1'));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1'), { status: 'archived' }));
  });
  it('the log: the registrar, principal and deputy list every post; others only published ones', async () => {
    for (const uid of ['registrar1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDocs(collection(as(uid), 'public_posts')));
    }
    await assertFails(getDocs(collection(as('bursar1'), 'public_posts')));
    await assertFails(getDocs(collection(as('askari1'), 'public_posts')));
    await assertFails(getDocs(collection(anon(), 'public_posts')));
  });
});
