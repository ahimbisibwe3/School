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
  it('a missed entry cannot be turned into a result; only the Registrar or an auto-verified assistant corrects', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), sittingPath('physio_1')),
      { outcome: 'fail', mark: 20, attempt: 1, ...stamp('registrar1') }));
    for (const uid of ['principal1', 'bursar1', 'askari1']) {
      await assertFails(updateDoc(doc(as(uid), sittingPath('anatomy_1')),
        { mark: 48, ...stamp(uid) }));
    }
  });
  it('nobody deletes a sitting', async () => {
    for (const uid of ['registrar1', 'principal1', 'regasst1']) {
      await assertFails(deleteDoc(doc(as(uid), sittingPath('anatomy_1'))));
    }
  });
  it('the Registrar saves a registration, whole and well formed', async () => {
    const path = regPath();
    await assertSucceeds(setDoc(doc(as('registrar1'), path), registration()));
    await assertSucceeds(setDoc(doc(as('registrar1'), path), registration({ papers: {} })));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'regasst2', 'askari1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), registration({}, uid)));
    }
    await assertFails(setDoc(doc(as('registrar1'), path), registration({ papers: [] })));
    await assertFails(setDoc(doc(as('registrar1'), path), registration({ sittingYear: '2' })));
    await assertFails(setDoc(doc(as('registrar1'), path), registration({ sittingSemester: 0 })));
    await assertFails(setDoc(doc(as('registrar1'), path), registration({ extra: 1 })));
    await assertFails(setDoc(doc(as('registrar1'), path), registration({ updatedBy: 'x' })));
  });
});
