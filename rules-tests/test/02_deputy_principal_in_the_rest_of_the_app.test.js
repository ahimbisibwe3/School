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
} = require('firebase/firestore');
const {
  subject,
  newPost,
  as,
  anon,
  student,
} = require('./_helpers');

describe('deputy principal in the rest of the app', () => {
  it('the deputy views academics but cannot change them, like the principal', async () => {
    await assertFails(setDoc(doc(as('deputy1'), 'subjects/ds1'), subject));
    await assertFails(updateDoc(doc(as('deputy1'), 'students/stu1'), { status: 'suspended' }));
  });

  it('custom-position staff cannot write academic structure', async () => {
    await assertFails(setDoc(doc(as('askari1'), 'subjects/ds2'), subject));
    await assertFails(updateDoc(doc(as('askari1'), 'students/stu1'), { status: 'suspended' }));
  });

  it('the deputy publishes to the Public Space as themselves, like the principal', async () => {
    await assertSucceeds(setDoc(doc(as('deputy1'), 'public_posts/d1'), newPost('deputy1', 'Deputy', 'deputyPrincipal', 'published')));
    await assertFails(setDoc(doc(as('deputy1'), 'public_posts/d2'), newPost('deputy1', 'Deputy', 'principal', 'published')));
  });

  it('custom-position staff read the Public Space and post live under their own name', async () => {
    await assertSucceeds(getDoc(doc(as('askari1'), 'public_posts/pub1')));
    await assertSucceeds(setDoc(doc(as('askari1'), 'public_posts/k1'), newPost('askari1', 'Askari', 'staffMember', 'published')));
    await assertFails(setDoc(doc(as('askari1'), 'public_posts/k2'), newPost('askari1', 'Askari', 'staffMember', 'pending')));
    await assertFails(setDoc(doc(as('askari1'), 'public_posts/k3'), newPost('askari1', 'The Principal', 'staffMember', 'published')));
  });

  it('the deputy moderates like the principal; custom-position staff cannot', async () => {
    const stamp = (uid, status) => ({ status, reviewedBy: uid, reviewedAt: serverTimestamp() });
    // Custom-position staff first: once the deputy publishes pend1 it is
    // public and anyone could read it.
    await assertFails(getDoc(doc(as('askari1'), 'public_posts/pend1')));
    await assertFails(updateDoc(doc(as('askari1'), 'public_posts/pend1'), stamp('askari1', 'published')));
    await assertFails(deleteDoc(doc(as('askari1'), 'public_posts/pend1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'public_posts/pend1')));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'public_posts/pend1'), stamp('deputy1', 'published')));
    await assertFails(deleteDoc(doc(as('deputy1'), 'public_posts/pub1')));
  });
});

describe('legacy admins collection is retired', () => {
  it('cannot be read or written by anyone', async () => {
    await assertFails(getDoc(doc(as('principal1'), 'admins/legacy')));
    await assertFails(getDoc(doc(anon(), 'admins/legacy')));
    await assertFails(setDoc(doc(as('attacker'), 'admins/attacker'), { name: 'A', email: 'a@example.com' }));
    await assertFails(setDoc(doc(as('principal1'), 'admins/principal1'), { name: 'P', email: 'p@example.com' }));
  });
});

describe('academic structure writes (the Registrar only)', () => {
  it('the registrar creates a subject; the principal cannot', async () => {
    await assertFails(setDoc(doc(as('principal1'), 'subjects/s2'), subject));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'subjects/s3'), subject));
  });

  it('bursar, suspended staff, tutors and signed-out users cannot', async () => {
    await assertFails(setDoc(doc(as('bursar1'), 'subjects/s4'), subject));
    await assertFails(setDoc(doc(as('registrar2'), 'subjects/s5'), subject));
    await assertFails(setDoc(doc(as('tutor1'), 'subjects/s6'), subject));
    await assertFails(setDoc(doc(anon(), 'subjects/s7'), subject));
  });

  it('registrar can update a student record, bursar cannot', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'students/stu1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('bursar1'), 'students/stu1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('principal1'), 'students/stu1'), { status: 'suspended' }));
  });

  it('a suspended tutor cannot suspend or edit other tutors', async () => {
    await assertFails(updateDoc(doc(as('tutor2'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'tutors/tutor2'), { status: 'active' }));
  });
});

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

describe('subjects and content items need a sign-in', () => {
  it('a signed-out visitor cannot read subjects or content items', async () => {
    await assertFails(getDoc(doc(anon(), 'subjects/s1')));
    await assertFails(getDocs(collection(anon(), 'subjects')));
    await assertFails(getDocs(collection(anon(), 'content_items')));
  });

  it('the Registrar side, Principal level and active tutors can', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1', 'tutor1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'subjects/s1')));
      await assertSucceeds(getDocs(collection(as(uid), 'subjects')));
      await assertSucceeds(getDocs(collection(as(uid), 'content_items')));
    }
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
