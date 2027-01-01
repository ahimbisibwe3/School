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
  it('the ID is the subject and the sitting; the fields are checked', async () => {
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, sittingPath('anatomy_9')), sitting({ sitting: 2 })));
    await assertFails(setDoc(doc(r, sittingPath('other_2')), sitting({ sitting: 2 })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_0')), sitting({ sitting: 0 })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, extra: 'x' })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, year: '1' })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, sittingSemester: 0 })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, admissionNumber: 7 })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, updatedBy: 'someoneelse' })));
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, updatedAt: new Date() })));
  });
  it('the ledger and the draft mark are saved together', async () => {
    const r = as('registrar1');
    const batch = writeBatch(r);
    batch.set(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, attempt: 2, outcome: 'pass', mark: 62 }));
    batch.set(doc(r, `uhpab_results/${key}`), {
      admissionNumber: key,
      units: { anatomy: { subjectName: 'Anatomy', year: 1, semester: 1, mark: 62, published: false } },
      ...stamp('registrar1'),
    }, { mergeFields: ['admissionNumber', new FieldPath('units', 'anatomy'), 'updatedBy', 'updatedAt'] });
    await assertSucceeds(batch.commit());
  });
});
