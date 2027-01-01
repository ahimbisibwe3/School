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
  it('the Registrar records a fail, a pass and a missed paper', async () => {
    const r = as('registrar1');
    await assertSucceeds(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, attempt: 2, outcome: 'pass', mark: 62 })));
    await assertSucceeds(setDoc(doc(r, sittingPath('nursing_3')),
      sitting({ subjectId: 'nursing', subjectName: 'Nursing', sitting: 3, attempt: 1 })));
    await assertSucceeds(setDoc(doc(r, sittingPath('chem_1')),
      missed({ subjectId: 'chem', subjectName: 'Chemistry' })));
    // Subject IDs may hold underscores.
    await assertSucceeds(setDoc(doc(r, sittingPath('nursing_y1_s1_anatomy_1')),
      sitting({ subjectId: 'nursing_y1_s1_anatomy' })));
  });
  it('nobody but the Registrar writes the ledger', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'regasst2', 'askari1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), sittingPath('anatomy_2')),
        sitting({ sitting: 2, attempt: 2 }, uid)));
    }
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), sittingPath('anatomy_2')),
      sitting({ sitting: 2, attempt: 2 })));
  });
});
