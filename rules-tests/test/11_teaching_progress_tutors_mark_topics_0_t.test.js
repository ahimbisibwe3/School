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
  subject,
  as,
} = require('./_helpers');

describe('Teaching progress: tutors mark topics 0 to 100', () => {
  const topics = ['Anatomy', 'Bones / Joints'];
  const divide = () => env.withSecurityRulesDisabled((ctx) =>
    updateDoc(doc(ctx.firestore(), 'subjects/s1'), { topics }));
  const assign = (tutorId, list) => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `tutor_assignments/${tutorId}_s1`),
      { tutorId, subjectId: 's1', topics: list }));
  const mark = (uid, id, percent, extra = {}) =>
    setDoc(doc(as(uid), `topic_progress/${id}`), {
      subjectId: 's1', percent, updatedBy: uid,
      updatedAt: serverTimestamp(), ...extra,
    });

  it('an assigned tutor marks an undivided subject and can change it', async () => {
    await assertSucceeds(mark('tutor1', 's1', 40));
    await assertSucceeds(mark('tutor1', 's1', 100));
    await assertSucceeds(mark('tutor1', 's1', 0));
  });

  it('only 0 to 100 as a whole number', async () => {
    for (const bad of [-1, 101, 50.5, '50']) {
      await assertFails(mark('tutor1', 's1', bad));
    }
  });

  it('others cannot mark progress', async () => {
    for (const uid of ['tutor2', 'tutor3', 'registrar1', 'principal1', 'askari1']) {
      await assertFails(mark(uid, 's1', 10));
    }
    await assertFails(mark('tutor1', 's1', 10, { updatedBy: 'tutor3' }));
    await assertFails(mark('tutor1', 's1', 10, { note: 'x' }));
    await assertFails(mark('tutor1', 'other', 10));
  });

  it('a tutor marks only the topics they cover', async () => {
    await divide();
    await assign('tutor1', ['Anatomy']);
    await assign('tutor3', ['Bones / Joints']);
    await assertSucceeds(mark('tutor1', 's1__Anatomy', 30, { topic: 'Anatomy' }));
    await assertSucceeds(mark('tutor3', 's1__Bones %2F Joints', 60, { topic: 'Bones / Joints' }));
    await assertFails(mark('tutor3', 's1__Anatomy', 90, { topic: 'Anatomy' }));
    await assertFails(mark('tutor1', 's1', 90));
  });

  it('the record must match a listed topic', async () => {
    await divide();
    await assertFails(mark('tutor1', 's1', 10));
    await assertFails(mark('tutor1', 's1__Biology', 10, { topic: 'Biology' }));
    await assertFails(mark('tutor1', 's1__wrong', 10, { topic: 'Anatomy' }));
  });

  it('staff and tutors read progress, signed-out visitors do not, nobody deletes it', async () => {
    await assertSucceeds(mark('tutor1', 's1', 20));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'topic_progress/s1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'topic_progress/s1')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'topic_progress/s1')));
    await assertFails(deleteDoc(doc(as('tutor1'), 'topic_progress/s1')));
  });
});
