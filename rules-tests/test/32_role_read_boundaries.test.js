'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, getDocs, setDoc, collection } = require('firebase/firestore');
const { env, as, anon } = require('./_helpers');

// Who may read the school's student records. Only the Registrar side and the
// Principal level read academic records; the Bursar side may look a student up
// by number for fees; a custom staff member (an Askari, a Chaplain), a Director
// and a tutor read none of them.
describe('role read boundaries: student records', () => {
  const RECORDS = ['student_results/ABC_1', 'student_discipline/ABC_1',
    'student_placements/ABC_1', 'student_attendance/ABC_1'];
  const LOOKUP = ['students/stu1', 'student_numbers/ABC_1'];

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      for (const path of [...RECORDS, ...LOOKUP]) {
        await setDoc(doc(db, path), { studentNumber: 'ABC/1', status: 'active' });
      }
      await setDoc(doc(db, 'settings/studentNumber'), { formats: ['x'] });
      await setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 10 });
    });
  });

  it('academic records: Registrar side and Principal level only', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      for (const path of RECORDS) await assertSucceeds(getDoc(doc(as(uid), path)));
    }
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'publisher1',
      'director1', 'tutor1', 'regasst2']) {
      for (const path of RECORDS) await assertFails(getDoc(doc(as(uid), path)));
    }
    for (const path of RECORDS) await assertFails(getDoc(doc(anon(), path)));
  });

  it('student lookup by number: also the Bursar side, never custom staff', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1', 'bursar1', 'bursarasst1']) {
      for (const path of LOOKUP) await assertSucceeds(getDoc(doc(as(uid), path)));
      await assertSucceeds(getDocs(collection(as(uid), 'students')));
    }
    for (const uid of ['askari1', 'publisher1', 'director1', 'tutor1', 'regasst2']) {
      for (const path of LOOKUP) await assertFails(getDoc(doc(as(uid), path)));
      await assertFails(getDocs(collection(as(uid), 'students')));
    }
  });

  it('the student number format and topic progress', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'bursar1', 'bursarasst1', 'tutor1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'settings/studentNumber')));
    }
    for (const uid of ['askari1', 'publisher1', 'director1']) {
      await assertFails(getDoc(doc(as(uid), 'settings/studentNumber')));
    }
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'tutor1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'topic_progress/s1')));
    }
    for (const uid of ['askari1', 'bursar1', 'director1']) {
      await assertFails(getDoc(doc(as(uid), 'topic_progress/s1')));
    }
  });
});

describe('role read boundaries: tutor records', () => {
  it('the Registrar side, Principal level and Directors read them; custom staff do not', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1', 'director1', 'director2']) {
      await assertSucceeds(getDocs(collection(as(uid), 'tutors')));
      await assertSucceeds(getDoc(doc(as(uid), 'tutor_assignments/tutor1_s1')));
    }
    for (const uid of ['askari1', 'publisher1', 'bursar1', 'bursarasst1', 'regasst2', 'director3']) {
      await assertFails(getDocs(collection(as(uid), 'tutors')));
      await assertFails(getDoc(doc(as(uid), 'tutor_assignments/tutor1_s1')));
    }
  });

  it('a tutor still reads only his own', async () => {
    await assertSucceeds(getDoc(doc(as('tutor1'), 'tutors/tutor1')));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'tutor_assignments/tutor1_s1')));
    await assertFails(getDoc(doc(as('tutor1'), 'tutors/tutor3')));
  });
});
