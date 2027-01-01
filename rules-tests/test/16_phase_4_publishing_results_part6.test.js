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
  it('one student is published and changed in a single batch', async () => {
    const r = as('registrar1');
    const batch = writeBatch(r);
    // The missed paper, the published entry, the draft mark made visible, the
    // status change and its log.
    const { mark, attempt, ...missed } = entry({ subjectId: 'chem', subjectName: 'Chemistry', outcome: 'missed' });
    batch.set(doc(r, sittingPath('chem_1')), { ...missed, published: true });
    batch.update(doc(r, sittingPath('anatomy_1')), { published: true, ...stamp('registrar1') });
    batch.set(doc(r, `uhpab_results/${key}`), {
      admissionNumber: key,
      units: { anatomy: { published: true } },
      publishedUnits: arrayUnion('anatomy'),
      ...stamp('registrar1'),
    }, { mergeFields: ['admissionNumber', new FieldPath('units', 'anatomy', 'published'), 'publishedUnits', 'updatedBy', 'updatedAt'] });
    batch.update(doc(r, `students/${person}`), { status: 'pushedBack' });
    batch.set(doc(r, 'lifecycle_log/b1'), logEntry());
    batch.set(doc(r, 'lifecycle_log/b2'), logEntry({ kind: 'missed', reason: 'Chemistry has no result.' }));
    await assertSucceeds(batch.commit());
  });
  it('an assistant does the status change and its log only while Auto-verify is on', async () => {
    const a = as('regasst1');
    const change = () => {
      const batch = writeBatch(a);
      batch.update(doc(a, `students/${person}`), { status: 'pushedBack' });
      batch.set(doc(a, 'lifecycle_log/b1'), logEntry({}, 'regasst1'));
      return batch.commit();
    };
    await switches({ registrar: false });
    await assertFails(change());
    await switches({ registrar: true });
    // A status change on its own is allowed (see Phase 5, batch 4), but not
    // with anything else changed beside it.
    await assertFails(updateDoc(doc(a, `students/${person}`), { status: 'suspended', name: 'Other' }));
    await assertSucceeds(change());
  });
});
