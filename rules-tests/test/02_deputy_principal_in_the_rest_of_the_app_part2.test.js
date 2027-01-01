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

describe('content uploads (assignment check)', () => {
  const item = (tutorId) => ({
    subjectId: 's1',
    category: 'Notes',
    fileName: 'notes.pdf',
    fileUrl: 'https://example.com/notes.pdf',
    storagePath: 'subjects/s1/content/notes.pdf',
    isArchived: false,
    uploadedByTutorId: tutorId,
  });

  it('an active tutor assigned to the subject can upload', async () => {
    await assertSucceeds(setDoc(doc(as('tutor1'), 'content_items/c1'), item('tutor1')));
  });

  it('an active tutor NOT assigned to the subject cannot', async () => {
    await assertFails(setDoc(doc(as('tutor3'), 'content_items/c2'), item('tutor3')));
  });

  it('a suspended tutor cannot, even if still assigned', async () => {
    await assertFails(setDoc(doc(as('tutor2'), 'content_items/c3'), item('tutor2')));
  });

  it('a tutor cannot upload on behalf of another tutor', async () => {
    await assertFails(setDoc(doc(as('tutor1'), 'content_items/c4'), item('tutor3')));
  });

  it('a signed-out user cannot upload', async () => {
    await assertFails(setDoc(doc(anon(), 'content_items/c5'), item('tutor1')));
  });

  it('a record cannot point outside its own subject folder', async () => {
    for (const [id, storagePath] of [
      ['c6', 'subjects/other/content/notes.pdf'],
      ['c7', 'x/notes.pdf'],
    ]) {
      await assertFails(setDoc(doc(as('tutor1'), `content_items/${id}`),
        { ...item('tutor1'), storagePath }));
    }
  });
});
