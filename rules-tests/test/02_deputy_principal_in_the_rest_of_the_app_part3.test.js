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

describe('content categories (the tutor\'s own label)', () => {
  const file = (category) => ({
    subjectId: 's1',
    fileName: 'notes.pdf',
    fileUrl: 'https://example.com/notes.pdf',
    storagePath: 'subjects/s1/content/notes.pdf',
    isArchived: false,
    uploadedByTutorId: 'tutor1',
    ...(category === undefined ? {} : { category }),
  });

  it('an assigned tutor may use any category of 2 to 60 characters', async () => {
    const db = as('tutor1');
    await assertSucceeds(setDoc(doc(db, 'content_items/cat1'), file('Handouts')));
    await assertSucceeds(setDoc(doc(db, 'content_items/cat2'), file('Week 3 clinical checklist')));
    await assertSucceeds(setDoc(doc(db, 'content_items/cat3'), file('x'.repeat(60))));
  });

  it('a missing, non-text, too short or too long category is refused', async () => {
    const db = as('tutor1');
    await assertFails(setDoc(doc(db, 'content_items/cat4'), file()));
    await assertFails(setDoc(doc(db, 'content_items/cat5'), file(7)));
    await assertFails(setDoc(doc(db, 'content_items/cat6'), file('A')));
    await assertFails(setDoc(doc(db, 'content_items/cat7'), file('x'.repeat(61))));
  });

  it('there is no shared category list any more', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'content_types/new1'), { name: 'Syllabus' }));
    await assertFails(setDoc(doc(as('tutor1'), 'content_types/new2'), { name: 'Syllabus' }));
  });

  it('a tutor can relabel their own file with a valid category', async () => {
    const ref = doc(as('tutor1'), 'content_items/existing1');
    await assertSucceeds(updateDoc(ref, { category: 'Past Papers' }));
    await assertSucceeds(updateDoc(ref, { category: 'x'.repeat(60) }));
  });

  it('a relabel with a too short, too long or non-text category is refused', async () => {
    const ref = doc(as('tutor1'), 'content_items/existing1');
    await assertFails(updateDoc(ref, { category: 'A' }));
    await assertFails(updateDoc(ref, { category: 'x'.repeat(61) }));
    await assertFails(updateDoc(ref, { category: 9 }));
  });

  it('a relabel cannot carry any other change', async () => {
    const ref = doc(as('tutor1'), 'content_items/existing1');
    await assertFails(updateDoc(ref, { category: 'Handouts', fileName: 'x.pdf' }));
  });

  it('another tutor, a suspended tutor or a stranger cannot relabel the file', async () => {
    for (const db of [as('tutor2'), as('tutor3'), anon()]) {
      await assertFails(updateDoc(doc(db, 'content_items/existing1'), { category: 'Handouts' }));
    }
  });
});
