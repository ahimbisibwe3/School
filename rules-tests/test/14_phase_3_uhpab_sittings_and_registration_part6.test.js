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
  writeBatch,
  FieldPath,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
} = require('./_helpers');

describe('Phase 3: UHPAB sittings and registration', () => {
  const key = 'ADM-JULY26-DNE-024';
  const person = 'pers1';
  const semesterKey = '2026-07-06';
  const sittingPath = (id) => `uhpab_attempts/${person}/sittings/${id}`;
  const regPath = (semester = semesterKey) => `uhpab_registration/${key}/semesters/${semester}`;
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const sitting = (extra = {}, uid = 'registrar1') => ({
    personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'fail', mark: 45, attempt: 1, ...stamp(uid), ...extra,
  });
  const missed = (extra = {}) => {
    const { mark, attempt, ...rest } = sitting({ outcome: 'missed' });
    return { ...rest, ...extra };
  };
  const registration = (extra = {}, uid = 'registrar1') => ({
    admissionNumber: key, semesterKey, sittingYear: 2, sittingSemester: 1,
    papers: { anatomy: { subjectName: 'Anatomy', year: 1, semester: 1, retake: true } },
    ...stamp(uid), ...extra,
  });
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: key, name: 'Stu', status: 'active' });
      await setDoc(doc(db, sittingPath('anatomy_1')), {
        personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
        year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
        outcome: 'fail', mark: 45, attempt: 1, updatedBy: 'registrar1', updatedAt: new Date(),
      });
      await setDoc(doc(db, sittingPath('physio_1')), {
        personId: person, admissionNumber: key, subjectId: 'physio', subjectName: 'Physiology',
        year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
        outcome: 'missed', updatedBy: 'registrar1', updatedAt: new Date(),
      });
      await setDoc(doc(db, regPath()), {
        admissionNumber: key, semesterKey, sittingYear: 1, sittingSemester: 1, papers: {},
        updatedBy: 'registrar1', updatedAt: new Date(),
      });
    });
  });
  const autoVerify = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  it('an assistant saves a registration only while Auto-verify is on', async () => {
    const path = regPath();
    // No switch stored means on.
    await assertSucceeds(setDoc(doc(as('regasst1'), path), registration({}, 'regasst1')));
    await autoVerify({ registrar: false });
    await assertFails(setDoc(doc(as('regasst1'), path), registration({}, 'regasst1')));
    // The Registrar is not held back, and the Bursar's switch is not theirs.
    await assertSucceeds(setDoc(doc(as('registrar1'), path), registration()));
    await autoVerify({ registrar: true, bursar: false });
    await assertSucceeds(setDoc(doc(as('regasst1'), path), registration({}, 'regasst1')));
  });
  it('an assistant records a sitting only while Auto-verify is on', async () => {
    const entry = (n) => sitting({ sitting: n, attempt: n }, 'regasst1');
    await assertSucceeds(setDoc(doc(as('regasst1'), sittingPath('anatomy_2')), entry(2)));
    await autoVerify({ registrar: false });
    await assertFails(setDoc(doc(as('regasst1'), sittingPath('anatomy_3')), entry(3)));
    await assertFails(updateDoc(doc(as('regasst1'), sittingPath('anatomy_1')),
      { mark: 48, ...stamp('regasst1') }));
    await assertSucceeds(setDoc(doc(as('registrar1'), sittingPath('anatomy_3')),
      sitting({ sitting: 3, attempt: 3 })));
  });
});
