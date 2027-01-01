'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
} = require('./_helpers');

describe('Subject topics: tutors share a subject by topic', () => {
  const topics = ['Anatomy', 'Physiology'];
  const subjectTopics = (list) => env.withSecurityRulesDisabled((ctx) =>
    updateDoc(doc(ctx.firestore(), 'subjects/s1'), { topics: list }));
  const assign = (tutorId, list) => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `tutor_assignments/${tutorId}_s1`),
      { tutorId, subjectId: 's1', ...(list ? { topics: list } : {}) }));
  const upload = (uid, id, extra = {}) => setDoc(doc(as(uid), `content_items/${id}`), {
    subjectId: 's1', category: 'Notes', fileName: 'n.pdf',
    fileUrl: 'https://example.com/n.pdf', storagePath: 'subjects/s1/content/n.pdf',
    isArchived: false, uploadedByTutorId: uid, ...extra,
  });
  it('only the registrar side gives a subject its topics', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'subjects/s1'), { topics: ['Anatomy'] }));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'subjects/s1'), { topics }));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics: 'Anatomy' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics: Array(51).fill('T') }));
  });
  it('a tutor is given the whole subject or topics from its list', async () => {
    await subjectTopics(topics);
    const db = as('registrar1');
    const set = (id, fields) => setDoc(doc(db, `tutor_assignments/${id}_s1`),
      { tutorId: id, subjectId: 's1', ...fields });
    await assertSucceeds(set('tutor3', { topics: ['Anatomy'] }));
    await assertSucceeds(set('tutor1', { topics: ['Anatomy', 'Physiology'] }));
    await assertSucceeds(set('tutor1', { topics: [] }));
    await assertSucceeds(set('tutor1', {}));
    await assertFails(set('tutor3', { topics: ['Biology'] }));
    await assertFails(set('tutor3', { topics: 'Anatomy' }));
    await assertFails(setDoc(doc(as('principal1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1', topics: ['Anatomy'] }));
  });
  it('a subject with no topics accepts no topic assignment', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1', topics: ['Anatomy'] }));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1' }));
  });
  it('a tutor given the whole subject uploads with any listed topic, or none', async () => {
    await subjectTopics(topics);
    await assertSucceeds(upload('tutor1', 'w1'));
    await assertSucceeds(upload('tutor1', 'w2', { topic: 'Anatomy' }));
    await assertFails(upload('tutor1', 'w3', { topic: 'Biology' }));
    await assertFails(upload('tutor1', 'w4', { topic: 7 }));
  });
  it('two tutors share a subject: each uploads only into their own topics', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Physiology']);
    await assign('tutor3', ['Anatomy']);
    await assertSucceeds(upload('tutor1', 'p1', { topic: 'Physiology' }));
    await assertFails(upload('tutor1', 'p2', { topic: 'Anatomy' }));
    await assertFails(upload('tutor1', 'p3'));
    await assertSucceeds(upload('tutor3', 'a1', { topic: 'Anatomy' }));
    await assertFails(upload('tutor3', 'a2', { topic: 'Physiology' }));
    await assertFails(upload('tutor3', 'a3'));
  });
  it('a tutor covering two topics may use either; the registrar uploads under any listed topic', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Anatomy', 'Physiology']);
    await assertSucceeds(upload('tutor1', 'b1', { topic: 'Anatomy' }));
    await assertSucceeds(upload('tutor1', 'b2', { topic: 'Physiology' }));
    await assertSucceeds(upload('registrar1', 'b3', { topic: 'Anatomy' }));
    await assertFails(upload('registrar1', 'b4', { topic: 'Biology' }));
  });
  it('a tutor cannot move a file to another topic', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Anatomy', 'Physiology']);
    await assertSucceeds(upload('tutor1', 'm1', { topic: 'Anatomy' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/m1'), { topic: 'Physiology' }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'content_items/m1'), { description: 'Week 1' }));
  });
});
