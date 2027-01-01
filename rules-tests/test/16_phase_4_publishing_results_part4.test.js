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
  it('the Registrar side writes the log; nobody edits or deletes it', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'lifecycle_log/l1'), logEntry()));
    for (const kind of ['missed', 'pushback', 'termination', 'completed', 'retake']) {
      await assertSucceeds(setDoc(doc(as('registrar1'), `lifecycle_log/k-${kind}`), logEntry({ kind })));
    }
    await assertSucceeds(setDoc(doc(as('regasst1'), 'lifecycle_log/a1'), logEntry({}, 'regasst1')));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'lifecycle_log/l2'), logEntry({}, uid)));
    }
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'lifecycle_log/l2'), logEntry()));
    await assertFails(updateDoc(doc(as('registrar1'), 'lifecycle_log/l1'), { reason: 'changed' }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'lifecycle_log/l1')));
  });
  it('a log entry is well formed and signed by its writer', async () => {
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ kind: 'expelled' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ reason: '' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ reason: 'x'.repeat(501) })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ semesterKey: 'July' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ admissionNumber: 'ab' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ extra: 1 })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ createdBy: 'someoneelse' })));
    // A client clock is never the server time. A minute in the past cannot
    // equal request.time by chance, which `new Date()` could when the emulator
    // handled the write in the same millisecond.
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ createdAt: new Date(Date.now() - 60000) })));
    const { reason, ...noReason } = logEntry();
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), noReason));
  });
});
