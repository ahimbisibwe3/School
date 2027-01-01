'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where, serverTimestamp } = require('firebase/firestore');
const { env, as } = require('./_helpers');

// A tutor is an active staff member holding the `tutor` role. A suspended,
// terminated or resigned tutor loses access.
describe('the tutor role on staff', () => {
  const member = (status, roles) => ({
    name: 'T', email: 't@example.com', role: 'staffMember', status,
    position: 'Tutor', roles, createdAt: new Date(),
  });
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'staff/tutstaff1'), member('active', ['tutor']));
      await setDoc(doc(db, 'staff/tutstaff2'), member('suspended', ['tutor']));
      await setDoc(doc(db, 'staff/tutstaff3'), member('terminated', ['tutor']));
      await setDoc(doc(db, 'staff/tutstaff4'), { ...member('terminated', ['tutor']), terminationReason: 'resigned' });
      await setDoc(doc(db, 'staff/plainstaff1'), member('active', []));
      // A tutor who was suspended.
      await setDoc(doc(db, 'staff/switched1'), member('suspended', ['tutor']));
      await setDoc(doc(db, 'topic_progress/p1'), {
        subjectId: 's1', topic: 'Heart', percent: 40, updatedBy: 'tutor1', updatedAt: new Date(),
      });
      await setDoc(doc(db, 'topic_progress/p2'), {
        subjectId: 's2', topic: 'Lungs', percent: 10, updatedBy: 'tutor1', updatedAt: new Date(),
      });
      // Everyone below is assigned to s1, so what separates them is their
      // status or role, not their subject. tutstaff5 teaches s2 only.
      await setDoc(doc(db, 'staff/tutstaff5'), member('active', ['tutor']));
      for (const id of ['tutstaff1', 'tutstaff2', 'tutstaff3', 'tutstaff4', 'plainstaff1',
        'switched1', 'tutor2']) {
        await setDoc(doc(db, `tutor_assignments/${id}_s1`), { tutorId: id, subjectId: 's1' });
      }
      await setDoc(doc(db, 'tutor_assignments/tutstaff5_s2'), { tutorId: 'tutstaff5', subjectId: 's2' });
    });
  });
  it('the Registrar side lists and reads tutors on staff; the Bursar side and custom staff do not', async () => {
    const tutors = (uid) => getDocs(query(collection(as(uid), 'staff'), where('roles', 'array-contains', 'tutor')));
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'director1']) {
      await assertSucceeds(tutors(uid));
      await assertSucceeds(getDoc(doc(as(uid), 'staff/tutstaff1')));
    }
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'publisher1']) {
      await assertFails(tutors(uid));
      await assertFails(getDoc(doc(as(uid), 'staff/tutstaff1')));
    }
    // A tutor still reads only their own staff record.
    await assertSucceeds(getDoc(doc(as('tutstaff1'), 'staff/tutstaff1')));
    await assertFails(getDoc(doc(as('tutstaff1'), 'staff/tutstaff5')));
  });
  it('a tutor reads the progress of the subjects they teach and no other', async () => {
    await assertSucceeds(getDoc(doc(as('tutstaff5'), 'topic_progress/p2')));
    await assertFails(getDoc(doc(as('tutstaff5'), 'topic_progress/p1')));
    await assertFails(getDoc(doc(as('tutor1'), 'topic_progress/p2')));
  });
  it('a tutor reads one subject by id, only when assigned, and never lists them', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'subjects/s1'), { name: 'Anatomy', programType: 'certificate' });
      await setDoc(doc(ctx.firestore(), 'subjects/s2'), { name: 'Physiology', programType: 'certificate' });
    });
    await assertSucceeds(getDoc(doc(as('tutstaff5'), 'subjects/s2')));
    await assertFails(getDoc(doc(as('tutstaff5'), 'subjects/s1')));
    await assertFails(getDocs(collection(as('tutstaff5'), 'subjects')));
  });
  it('a tutor reads the files of their subjects and the ones they uploaded, no one else\'s', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'content_items/f1'), { subjectId: 's1', uploadedByTutorId: 'tutor1', isArchived: false });
      await setDoc(doc(db, 'content_items/f2'), { subjectId: 's2', uploadedByTutorId: 'tutstaff5', isArchived: false });
    });
    await assertSucceeds(getDoc(doc(as('tutstaff5'), 'content_items/f2')));
    await assertFails(getDoc(doc(as('tutstaff5'), 'content_items/f1')));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'content_items/f1')));
    await assertFails(getDoc(doc(as('tutor1'), 'content_items/f2')));
  });
  it('an active staff member with the tutor role reads what tutors read', async () => {
    await assertSucceeds(getDoc(doc(as('tutstaff1'), 'topic_progress/p1')));
  });
  it('a staff member without the tutor role gets nothing from it', async () => {
    await assertFails(getDoc(doc(as('plainstaff1'), 'topic_progress/p1')));
  });
  it('suspended, terminated and resigned tutors get no data', async () => {
    for (const uid of ['tutstaff2', 'tutstaff3', 'tutstaff4', 'tutor2', 'switched1']) {
      await assertFails(getDoc(doc(as(uid), 'topic_progress/p1')));
    }
  });
  it('the Principal can grant the tutor role, and only the known roles', async () => {
    const give = (roles) => updateDoc(doc(as('principal1'), 'staff/plainstaff1'), {
      roles, updatedBy: 'principal1', updatedAt: serverTimestamp(),
    });
    await assertSucceeds(give(['tutor']));
    await assertFails(give(['tutor', 'nurse']));
    await assertFails(give(['tutor', 'dean']));
    await assertFails(give(['tutor', 'tutor']));
  });
});
