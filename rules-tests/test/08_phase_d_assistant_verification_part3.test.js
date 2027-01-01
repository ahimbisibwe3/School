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
  it('the owner edits a post, and the old text is kept as version 1, then 2', async () => {
    await assertSucceeds(edit('tutor1', 'pub1', {}));
    await assertSucceeds(edit('tutor1', 'pub1', { title: 'Newer title' }, { n: 2, saved: { title: 'New title' } }));
  });
  it('an edit must save the old text in the same batch, and keep the count right', async () => {
    await assertFails(edit('tutor1', 'pub1', {}, { skipVersion: true }));
    await assertFails(edit('tutor1', 'pub1', { version: 5 }));
    await assertFails(edit('tutor1', 'pub1', {}, { saved: { title: 'Not the real old title' } }));
  });
  it('an edit must stay well-formed and change nothing but the text fields', async () => {
    await assertFails(edit('tutor1', 'pub1', { title: 'Hi' }));
    await assertFails(edit('tutor1', 'pub1', { category: 'spam' }));
    await assertFails(edit('tutor1', 'pub1', { category: 'event' }));
    await assertFails(edit('tutor1', 'pub1', { status: 'archived' }));
    await assertFails(edit('tutor1', 'pub1', { authorName: 'Someone else' }));
    await assertFails(edit('tutor1', 'pub1', { attachments: ['a.jpg'] }));
    await assertFails(edit('tutor1', 'pub1', { mediaUrl: 'http://example.com/a.mp4' }));
    await assertSucceeds(edit('tutor1', 'pub1', { mediaUrl: 'https://example.com/a.mp4' }));
  });
  it('only the owner edits; nobody else, not even an admin', async () => {
    for (const uid of ['tutor3', 'principal1', 'deputy1', 'registrar1', 'bursar1', 'askari1']) {
      await assertFails(edit(uid, 'pub1', {}));
    }
  });
  it('the old versions are read by the owner and the log readers only, and never changed', async () => {
    await assertSucceeds(edit('tutor1', 'pub1', {}));
    for (const uid of ['tutor1', 'principal1', 'deputy1', 'registrar1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'public_posts/pub1/versions/1')));
    }
    for (const uid of ['bursar1', 'tutor3', 'askari1']) {
      await assertFails(getDoc(doc(as(uid), 'public_posts/pub1/versions/1')));
    }
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1/versions/1')));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1/versions/1'), { title: 'Rewritten' }));
    await assertFails(deleteDoc(doc(as('tutor1'), 'public_posts/pub1/versions/1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'public_posts/pub1/versions/1')));
  });
  it('the owner deletes a post: it is hidden from the public but stays in the log', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertSucceeds(hide('tutor1', 'pub1'));
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertFails(getDoc(doc(as('tutor3'), 'public_posts/pub1')));
    for (const uid of ['tutor1', 'principal1', 'deputy1', 'registrar1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'public_posts/pub1')));
    }
    await assertFails(edit('tutor1', 'pub1', {}));
  });
  it('only the owner hides their own post', async () => {
    for (const uid of ['tutor3', 'registrar1', 'bursar1', 'askari1']) {
      await assertFails(hide(uid, 'pub1'));
    }
    await assertFails(updateDoc(doc(as('tutor2'), 'public_posts/pub1'), { status: 'deleted', deletedAt: serverTimestamp() }));
  });
});
