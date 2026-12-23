'use strict';

const path = require('path');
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
  query,
  where,
} = require('firebase/firestore');
const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 6, student questions', () => {
  const KEY = 'ABC_1';
  const question = (extra = {}) => ({
    admissionKey: KEY, studentName: 'Student', subjectId: 's1', topic: '', itemId: 'existing1',
    itemName: 'a.pdf', text: 'Why?', createdAt: new Date(), status: 'open', removed: false, ...extra,
  });
  const at = (db, id = 'q1') => doc(db, `student_questions/${id}`);
  const answer = (uid, name, extra = {}) => ({
    answer: 'Because.', tutorId: uid, tutorName: name, answeredAt: serverTimestamp(), status: 'answered', ...extra,
  });
  const takeDown = (uid) => ({ removed: true, removedBy: uid, removedAt: serverTimestamp() });
  const list = (db, ...filters) => getDocs(query(collection(db, 'student_questions'), ...filters));
  const visible = where('removed', '==', false);

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'student_links/lk1'), { studentId: 'stu1', admissionNumber: 'ABC/1', admissionKey: KEY, linkedAt: new Date() });
      await setDoc(doc(db, 'student_links/lk2'), { studentId: 'stu2', admissionNumber: 'OTHER/2', admissionKey: 'OTHER_2', linkedAt: new Date() });
      await setDoc(at(db), question());
      await setDoc(at(db, 'gone'), question({ removed: true }));
    });
  });

  it('is read by the asker, the subject tutor, Registrar side and Principal level', async () => {
    for (const db of [student('lk1'), as('tutor1'), as('registrar1'), as('regasst1'), as('principal1'), as('deputy1')]) {
      await assertSucceeds(getDoc(at(db)));
    }
    for (const db of [student('lk2'), as('tutor3'), as('tutor2'), as('bursar1'), as('askari1'), anon()]) {
      await assertFails(getDoc(at(db)));
    }
  });

  it('hides a removed one from the student and tutors', async () => {
    for (const db of [student('lk1'), as('tutor1')]) await assertFails(getDoc(at(db, 'gone')));
    await assertSucceeds(getDoc(at(as('registrar1'), 'gone')));
  });

  it('can be listed with the filters the app uses', async () => {
    await assertSucceeds(list(student('lk1'), where('admissionKey', '==', KEY), visible));
    await assertSucceeds(list(as('tutor1'), where('subjectId', '==', 's1'), visible));
    await assertSucceeds(list(as('registrar1')));
    await assertFails(list(student('lk2'), where('admissionKey', '==', KEY), visible));
    await assertFails(list(as('tutor1'), where('subjectId', '==', 's1')));
    await assertFails(list(as('tutor3'), where('subjectId', '==', 's1'), visible));
  });

  it('a tutor with set topics sees only those', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'tutor_assignments/tutor1_s1'), { tutorId: 'tutor1', subjectId: 's1', topics: ['Bones'] });
    });
    await assertFails(getDoc(at(as('tutor1'))));
    await assertSucceeds(list(as('tutor1'), where('subjectId', '==', 's1'), visible, where('topic', 'in', ['Bones'])));
  });

  it('is answered once by an assigned tutor, who may then edit it', async () => {
    await assertFails(updateDoc(at(as('tutor3')), answer('tutor3', 'U')));
    await assertFails(updateDoc(at(as('tutor1')), answer('tutor1', 'Someone else')));
    await assertFails(updateDoc(at(as('tutor1')), answer('tutor1', 'T', { text: 'Changed' })));
    await assertFails(updateDoc(at(as('tutor1')), answer('tutor1', 'T', { answer: 'x'.repeat(2001) })));
    await assertFails(updateDoc(at(as('registrar1')), answer('registrar1', 'Registrar')));
    await assertSucceeds(updateDoc(at(as('tutor1')), answer('tutor1', 'T')));
    await assertSucceeds(updateDoc(at(as('tutor1')), answer('tutor1', 'T', { answer: 'Better.' })));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' });
    });
    await assertFails(updateDoc(at(as('tutor3')), answer('tutor3', 'U')));
  });

  it('is removed by the Registrar or Principal level only, never created or deleted', async () => {
    for (const uid of ['tutor1', 'regasst1', 'bursar1']) await assertFails(updateDoc(at(as(uid)), takeDown(uid)));
    await assertSucceeds(updateDoc(at(as('deputy1')), takeDown('deputy1')));
    for (const db of [student('lk1'), as('registrar1'), as('principal1')]) {
      await assertFails(setDoc(at(db, 'new'), question()));
      await assertFails(deleteDoc(at(db)));
    }
  });
});

describe('admission applications', () => {
  it('are reached through the Worker only, never by an app', async () => {
    for (const path of ['admission_applications/a1', 'admission_submissions/a1',
      'admission_references/CONFIGSCH-2026-000001', 'admission_transactions/mtn_TX1',
      'admission_settings/payment']) {
      for (const context of [env.unauthenticatedContext(),
        env.authenticatedContext('registrar1')]) {
        await assertFails(getDoc(doc(context.firestore(), path)));
        await assertFails(setDoc(doc(context.firestore(), path), { status: 'submitted' }));
      }
    }
  });
});
