'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  writeBatch,
  FieldPath,
  arrayUnion,
} = require('firebase/firestore');

const {
  env,
  as,
  student,
} = require('./_helpers');

describe('Phase 4: publishing results', () => {
  const key = 'ADM-JULY26-DNE-024';
  const person = 'pers1';
  const semesterKey = '2026-07-06';
  const sittingPath = (id) => `uhpab_attempts/${person}/sittings/${id}`;
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const entry = (extra = {}, uid = 'registrar1') => ({
    personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'fail', mark: 45, attempt: 1, ...stamp(uid), ...extra,
  });
  const seeded = (extra = {}) => ({
    personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'fail', mark: 45, attempt: 1, updatedBy: 'registrar1', updatedAt: new Date(), ...extra,
  });
  const logEntry = (extra = {}, uid = 'registrar1') => ({
    kind: 'pushback', personId: person, admissionNumber: key, studentName: 'Stu',
    semesterKey, reason: '3 papers failed or missed in the semester.',
    createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const publishRecord = (extra = {}, uid = 'registrar1') => ({
    semesterKey, verified: true, headline: '1 pushback, 3 retakes', students: 12,
    pushbacks: 1, terminations: 0, completed: 0, retakeStudents: 0,
    retakePapers: 3, missedPapers: 2, publishedBy: uid, publishedAt: serverTimestamp(), ...extra,
  });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: key, name: 'Stu', status: 'active' });
      await setDoc(doc(db, sittingPath('anatomy_1')), seeded());
      await setDoc(doc(db, sittingPath('physio_1')), seeded({ subjectId: 'physio', subjectName: 'Physiology', outcome: 'pass', mark: 70, published: true }));
    });
  });
  it('the Registrar, assistants and Principal read the log; others do not', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'lifecycle_log/l1'), { kind: 'pushback', semesterKey });
    });
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'lifecycle_log/l1')));
    }
    for (const uid of ['bursar1', 'askari1', 'tutor1', 'regasst2']) {
      await assertFails(getDoc(doc(as(uid), 'lifecycle_log/l1')));
    }
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'lifecycle_log/l1')));
  });
  it('the Registrar side records a publish, once, with the marks verified', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_publishes/p1'), publishRecord()));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), 'uhpab_publishes/p2'), publishRecord({}, uid)));
    }
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ verified: false })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ semesterKey: 'July' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ pushbacks: -1 })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ students: '12' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ headline: '' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ publishedBy: 'x' })));
    // A client clock is never the server time. A minute in the past cannot
    // equal request.time by chance, which `new Date()` could when the emulator
    // handled the write in the same millisecond.
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ publishedAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ extra: 1 })));
    await assertFails(updateDoc(doc(r, 'uhpab_publishes/p1'), { students: 99 }));
    await assertFails(deleteDoc(doc(r, 'uhpab_publishes/p1')));
    for (const uid of ['registrar1', 'regasst1', 'principal1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'uhpab_publishes/p1')));
    }
    await assertFails(getDoc(doc(as('tutor1'), 'uhpab_publishes/p1')));
  });
});
