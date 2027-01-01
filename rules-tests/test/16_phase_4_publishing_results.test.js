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
  it('only the Registrar side publishes an entry, once, and never takes it back', async () => {
    const publish = (uid, id = 'anatomy_1') =>
      updateDoc(doc(as(uid), sittingPath(id)), { published: true, ...stamp(uid) });
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(publish(uid));
    }
    await assertFails(updateDoc(doc(as('registrar2'), sittingPath('anatomy_1')),
      { published: true, ...stamp('registrar2') }));
    await assertSucceeds(publish('registrar1'));
    // Not twice, and not back.
    await assertFails(publish('registrar1'));
    await assertFails(updateDoc(doc(as('registrar1'), sittingPath('physio_1')),
      { published: false, ...stamp('registrar1') }));
  });
  it('an assistant publishes an entry only while Auto-verify is on', async () => {
    const publish = () => updateDoc(doc(as('regasst1'), sittingPath('anatomy_1')),
      { published: true, ...stamp('regasst1') });
    await switches({ registrar: false });
    await assertFails(publish());
    await switches({ registrar: true });
    await assertSucceeds(publish());
  });
  it('publishing changes nothing else about the entry', async () => {
    const r = as('registrar1');
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, mark: 80, outcome: 'pass', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, attempt: 2, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: 'yes', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, updatedBy: 'x', updatedAt: serverTimestamp() }));
  });
});
