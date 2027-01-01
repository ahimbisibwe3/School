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
  it('correcting a published mark must say so, and the flag stays', async () => {
    const r = as('registrar1');
    // Unpublished: as before, with no flag.
    await assertSucceeds(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'pass', mark: 55, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { mark: 60, corrected: true, ...stamp('registrar1') }));
    // Published: flagged, or refused.
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, corrected: false, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, corrected: true, ...stamp('registrar1') }));
    // Once flagged it stays flagged.
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 76, corrected: false, ...stamp('registrar1') }));
    // Leaving the flag alone keeps it; the flag cannot be cleared.
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 76, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 77, corrected: true, ...stamp('registrar1') }));
    // A correction cannot also publish.
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { mark: 52, published: true, ...stamp('registrar1') }));
  });
  it('an assistant corrects an unpublished mark but must flag a published one', async () => {
    await assertSucceeds(updateDoc(doc(as('regasst1'), sittingPath('anatomy_1')),
      { mark: 48, ...stamp('regasst1') }));
    await assertFails(updateDoc(doc(as('regasst1'), sittingPath('physio_1')),
      { mark: 71, ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), sittingPath('physio_1')),
      { mark: 71, corrected: true, ...stamp('regasst1') }));
  });
});
