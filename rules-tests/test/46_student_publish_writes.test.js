'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, writeBatch, serverTimestamp } = require('firebase/firestore');
const { env, as } = require('./_helpers');

// Publishing one student's marks writes the same things the semester publish
// does, for one student: publish the typed sittings, record a paper with no
// result as missed, and log it. It never writes a status.
describe('publishing one student\'s marks', () => {
  const person = 'pers1';
  const key = 'ADM-JULY26-DNE-024';
  const semesterKey = '2026-07-06';
  const sittingPath = (id) => `uhpab_attempts/${person}/sittings/${id}`;
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const missed = (uid, extra = {}) => ({
    personId: person, admissionNumber: key, subjectId: 'chem', subjectName: 'Chemistry',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'missed', published: true, ...stamp(uid), ...extra,
  });
  const log = (uid, extra = {}) => ({
    kind: 'missed', personId: person, admissionNumber: key, studentName: 'Stu', semesterKey,
    reason: 'Chemistry was not sat.', createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const publish = (uid, { second = false } = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, sittingPath('anatomy_1')), { published: true, ...stamp(uid) });
    batch.set(doc(db, sittingPath('chem_1')), missed(uid));
    batch.set(doc(db, `lifecycle_log/l-${uid}`), log(uid));
    return batch.commit();
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: key, name: 'Stu', status: 'active' });
      await setDoc(doc(db, sittingPath('anatomy_1')), {
        personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
        year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
        outcome: 'pass', mark: 62, attempt: 1, updatedBy: 'registrar1', updatedAt: new Date(),
      });
    });
  });

  it('the Registrar and an active assistant publish a sitting, record a missed paper and log it', async () => {
    await assertSucceeds(publish('registrar1'));
  });

  it('an active Registrar assistant can too', async () => {
    await assertSucceeds(publish('regasst1'));
  });

  it('nobody else can', async () => {
    for (const uid of ['bursar1', 'bursarasst1', 'askari1', 'tutor1', 'director1', 'regasst2', 'registrar2']) {
      await assertFails(publish(uid));
    }
  });

  it('a sitting is published once, so the same paper cannot be published twice', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), sittingPath('anatomy_1')), {
        personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
        year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
        outcome: 'pass', mark: 62, attempt: 1, published: true, updatedBy: 'registrar1', updatedAt: new Date(),
      });
    });
    await assertFails(publish('registrar1'));
  });

  it('a missed paper carries no mark and no attempt', async () => {
    const db = as('registrar1');
    await assertFails(setDoc(doc(db, sittingPath('chem_1')), missed('registrar1', { mark: 10 })));
    await assertFails(setDoc(doc(db, sittingPath('chem_1')), missed('registrar1', { attempt: 1 })));
    await assertSucceeds(setDoc(doc(db, sittingPath('chem_1')), missed('registrar1')));
  });

  it('the log is honest: the kind, the signed-in person and the server time', async () => {
    const db = as('registrar1');
    await assertFails(setDoc(doc(db, 'lifecycle_log/bad1'), log('registrar1', { createdBy: 'someone_else' })));
    await assertFails(setDoc(doc(db, 'lifecycle_log/bad2'), log('registrar1', { createdAt: new Date() })));
    await assertFails(setDoc(doc(db, 'lifecycle_log/bad3'), log('registrar1', { kind: 'nonsense' })));
    await assertFails(setDoc(doc(as('bursar1'), 'lifecycle_log/bad4'), log('bursar1')));
  });
});
