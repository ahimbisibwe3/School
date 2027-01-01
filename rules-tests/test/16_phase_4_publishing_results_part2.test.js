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
  it('a missed paper is created already published, by the Registrar only', async () => {
    const { mark, attempt, ...base } = entry({ subjectId: 'chem', subjectName: 'Chemistry', outcome: 'missed' });
    await assertSucceeds(setDoc(doc(as('registrar1'), sittingPath('chem_1')), { ...base, published: true }));
    await assertFails(setDoc(doc(as('regasst1'), sittingPath('chem_1')),
      { ...base, published: true, updatedBy: 'regasst1' }));
    // An assistant may still create an unpublished entry (Auto-verify on).
    await assertSucceeds(setDoc(doc(as('regasst1'), sittingPath('bio_1')),
      entry({ subjectId: 'bio', subjectName: 'Biology' }, 'regasst1')));
    await assertSucceeds(setDoc(doc(as('regasst1'), sittingPath('zoo_1')),
      entry({ subjectId: 'zoo', subjectName: 'Zoology', published: false }, 'regasst1')));
  });
  it('an entry is never created corrected', async () => {
    await assertFails(setDoc(doc(as('registrar1'), sittingPath('chem_1')),
      entry({ subjectId: 'chem', corrected: true })));
    await assertFails(setDoc(doc(as('registrar1'), sittingPath('chem_1')),
      entry({ subjectId: 'chem', published: 'yes' })));
  });
});
