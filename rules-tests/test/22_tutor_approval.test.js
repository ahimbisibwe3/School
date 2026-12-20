'use strict';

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
  query,
  where,
  deleteField,
} = require('firebase/firestore');
const {
  subject,
  reinstate,
  as,
  seedTerminated,
} = require('./_helpers');

describe('tutor approval', () => {
  const pendingPost = (uid, name, role) => ({
    title: 'Hello there', body: 'Body', category: 'announcement',
    authorId: uid, authorName: name, authorRole: role,
    status: 'published', createdAt: serverTimestamp(),
  });

  it('a new tutor can register only as pending', async () => {
    const mk = (status) => ({ name: 'New Tutor', email: 'nt@example.com', status });
    await assertFails(setDoc(doc(as('newtutor'), 'tutors/newtutor'), mk('active')));
    await assertFails(setDoc(doc(as('newtutor'), 'tutors/newtutor'), mk('suspended')));
    await assertSucceeds(setDoc(doc(as('newtutor'), 'tutors/newtutor'), mk('pending')));
  });

  it('a pending tutor can do nothing: no posts, no uploads', async () => {
    const db = as('tutorP');
    await assertFails(setDoc(doc(db, 'public_posts/pp1'), pendingPost('tutorP', 'Pending', 'tutor')));
    await assertFails(setDoc(doc(db, 'content_items/pc1'), {
      subjectId: 's1', category: 'Notes', fileName: 'a.pdf',
      fileUrl: 'https://example.com/a.pdf', storagePath: 'x/a.pdf',
      isArchived: false, uploadedByTutorId: 'tutorP',
    }));
  });

  it('the Registrar cannot approve a tutor', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/tutorP'), { status: 'active' }));
  });

  it('the Principal approves', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'tutors/tutorP'), { status: 'active' }));
  });

  it('the Deputy Principal approves', async () => {
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'tutors/tutorP'), { status: 'active' }));
  });

  it('the Bursar, an assistant, another tutor and the tutor themselves cannot approve', async () => {
    await assertFails(updateDoc(doc(as('bursar1'), 'tutors/tutorP'), { status: 'active' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'tutors/tutorP'), { status: 'active' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'tutors/tutorP'), { status: 'active' }));
    await assertFails(updateDoc(doc(as('tutorP'), 'tutors/tutorP'), { status: 'active' }));
    await assertFails(updateDoc(doc(as('registrar2'), 'tutors/tutorP'), { status: 'active' }));
  });

  it('approval changes only the status, and a pending tutor is not suspended or terminated', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/tutorP'), { status: 'active', name: 'Renamed' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/tutorP'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('principal1'), 'tutors/tutorP'), { status: 'terminated' }));
  });

  it('an approved tutor can post under their name', async () => {
    await updateDoc(doc(as('principal1'), 'tutors/tutorP'), { status: 'active' });
    await assertSucceeds(setDoc(doc(as('tutorP'), 'public_posts/pp2'), pendingPost('tutorP', 'Pending', 'tutor')));
  });

  it('Principal level rejects a pending tutor by removing the record', async () => {
    await assertFails(deleteDoc(doc(as('bursar1'), 'tutors/tutorP')));
    await assertFails(deleteDoc(doc(as('regasst1'), 'tutors/tutorP')));
    await assertFails(deleteDoc(doc(as('tutor1'), 'tutors/tutorP')));
    await assertFails(deleteDoc(doc(as('tutorP'), 'tutors/tutorP')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'tutors/tutorP')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'tutors/tutorP')));
  });

  it('the Principal can reject too, and an active tutor is not removable this way', async () => {
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'tutors/tutorP')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'tutors/tutor1')));
  });
});

describe('departed tutor audit and fresh start', () => {
  beforeEach(seedTerminated);

  const signOff = (extra = {}) => ({
    auditReviewedAt: serverTimestamp(),
    auditReviewedBy: 'registrar1',
    auditNote: 'Files checked',
    ...extra,
  });

  it('the Registrar signs off the audit of a terminated tutor', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff()));
  });

  it('the sign-off is the Registrar\'s (or an assistant\'s), for a terminated tutor only, with only its own fields', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'tutors/gone_tutor'), signOff({ auditReviewedBy: 'principal1' })));
    await assertFails(updateDoc(doc(as('bursar1'), 'tutors/gone_tutor'), signOff({ auditReviewedBy: 'bursar1' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/tutor1'), signOff()));
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff({ name: 'Renamed' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff({ auditReviewedBy: 'someone_else' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff({ auditNote: 'x'.repeat(501) })));
  });

  it('the sign-off does not let the Registrar reinstate or change the status', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff({ status: 'active' })));
  });

  it('reinstating clears the old assignments and any audit sign-off in the same batch', async () => {
    await updateDoc(doc(as('registrar1'), 'tutors/gone_tutor'), signOff());
    const db = as('director1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'tutors/gone_tutor'), {
      ...reinstate('director1'),
      auditReviewedAt: deleteField(),
      auditReviewedBy: deleteField(),
      auditNote: deleteField(),
    });
    batch.delete(doc(db, 'tutor_assignments/gone_tutor_s1'));
    await assertSucceeds(batch.commit());
  });

  it('the Principal cannot delete the assignments of an active tutor', async () => {
    await assertFails(deleteDoc(doc(as('principal1'), 'tutor_assignments/tutor1_s1')));
  });

  it('while the tutor stays terminated the old assignments stay put for the Registrar', async () => {
    await assertFails(deleteDoc(doc(as('bursar1'), 'tutor_assignments/gone_tutor_s1')));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'tutor_assignments/gone_tutor_s1')));
  });
});

describe('narrower tutor and assignment reads', () => {
  it('a tutor reads their own profile but not another tutor\'s', async () => {
    await assertSucceeds(getDoc(doc(as('tutor1'), 'tutors/tutor1')));
    await assertFails(getDoc(doc(as('tutor1'), 'tutors/tutor3')));
    await assertFails(getDocs(collection(as('tutor1'), 'tutors')));
  });

  it('active staff read every tutor profile', async () => {
    await assertSucceeds(getDocs(collection(as('registrar1'), 'tutors')));
    await assertSucceeds(getDocs(collection(as('principal1'), 'tutors')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'tutors/tutor1')));
  });

  it('a suspended staff member reads no tutor profiles', async () => {
    await assertFails(getDocs(collection(as('registrar2'), 'tutors')));
  });

  it('a tutor reads their own assignments, one by one or as a query', async () => {
    await assertSucceeds(getDoc(doc(as('tutor1'), 'tutor_assignments/tutor1_s1')));
    // Not assigned to this subject: the answer is "not found", not an error.
    const none = await assertSucceeds(getDoc(doc(as('tutor1'), 'tutor_assignments/tutor1_s9')));
    assert.strictEqual(none.exists(), false);
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'tutor_assignments'), where('tutorId', '==', 'tutor1'))));
  });

  it('a tutor cannot read another tutor\'s assignments or list them all', async () => {
    await assertFails(getDoc(doc(as('tutor3'), 'tutor_assignments/tutor1_s1')));
    await assertFails(getDocs(query(collection(as('tutor3'), 'tutor_assignments'), where('tutorId', '==', 'tutor1'))));
    await assertFails(getDocs(collection(as('tutor3'), 'tutor_assignments')));
  });

  it('staff list assignments by subject', async () => {
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'tutor_assignments'), where('subjectId', '==', 's1'))));
  });
});
