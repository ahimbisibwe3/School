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
    await assertFails(updateDoc(doc(as('tutor2'), 'staff/tutor1'), { status: 'suspended' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'staff/tutor2'), { status: 'active' }));
  });
});
