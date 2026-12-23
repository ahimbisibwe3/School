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

  it('the outcome must agree with the mark and the attempt', async () => {
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, sittingPath('a_2')),
      sitting({ subjectId: 'a', sitting: 2, outcome: 'pass', mark: 49.5 })));
    await assertFails(setDoc(doc(r, sittingPath('a_2')),
      sitting({ subjectId: 'a', sitting: 2, outcome: 'fail', mark: 50 })));
    await assertSucceeds(setDoc(doc(r, sittingPath('a_2')),
      sitting({ subjectId: 'a', sitting: 2, outcome: 'pass', mark: 50 })));
    await assertFails(setDoc(doc(r, sittingPath('b_1')),
      sitting({ subjectId: 'b', mark: 101 })));
    await assertFails(setDoc(doc(r, sittingPath('b_1')),
      sitting({ subjectId: 'b', mark: -1 })));
    await assertFails(setDoc(doc(r, sittingPath('b_1')),
      sitting({ subjectId: 'b', attempt: 0 })));
    await assertFails(setDoc(doc(r, sittingPath('b_1')),
      sitting({ subjectId: 'b', attempt: 1.5 })));
    await assertFails(setDoc(doc(r, sittingPath('b_1')),
      sitting({ subjectId: 'b', outcome: 'maybe' })));
  });

  it('a pass or fail needs a mark and an attempt; a missed paper has neither', async () => {
    const r = as('registrar1');
    const { mark, ...noMark } = sitting({ subjectId: 'c' });
    const { attempt, ...noAttempt } = sitting({ subjectId: 'c' });
    await assertFails(setDoc(doc(r, sittingPath('c_1')), noMark));
    await assertFails(setDoc(doc(r, sittingPath('c_1')), noAttempt));
    await assertFails(setDoc(doc(r, sittingPath('c_1')), missed({ subjectId: 'c', mark: 40 })));
    await assertFails(setDoc(doc(r, sittingPath('c_1')), missed({ subjectId: 'c', attempt: 1 })));
    await assertSucceeds(setDoc(doc(r, sittingPath('c_1')), missed({ subjectId: 'c' })));
  });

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

  it('the Registrar, assistants and Principal read the ledger; others do not', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), sittingPath('anatomy_1'))));
      await assertSucceeds(getDocs(collection(as(uid), `uhpab_attempts/${person}/sittings`)));
    }
    for (const uid of ['bursar1', 'askari1', 'tutor1', 'regasst2']) {
      await assertFails(getDoc(doc(as(uid), sittingPath('anatomy_1'))));
    }
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), sittingPath('anatomy_1'))));
  });

  it('the Registrar corrects a mark; the paper and the attempt stay', async () => {
    const r = as('registrar1');
    await assertSucceeds(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'pass', mark: 52, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'fail', mark: 31, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'pass', mark: 40, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { attempt: 2, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { subjectId: 'physio', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { sitting: 2, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'missed', ...stamp('registrar1') }));
  });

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

  it('an assistant records a publish only while Auto-verify is on', async () => {
    const record = {
      semesterKey: '2026-07-06', verified: true, headline: 'x', students: 1, pushbacks: 0,
      terminations: 0, completed: 0, retakeStudents: 0, retakePapers: 0, missedPapers: 0,
      publishedBy: 'regasst1', publishedAt: serverTimestamp(),
    };
    await autoVerify({ registrar: false });
    await assertFails(setDoc(doc(as('regasst1'), 'uhpab_publishes/p-off'), record));
    await autoVerify({ registrar: true });
    await assertSucceeds(setDoc(doc(as('regasst1'), 'uhpab_publishes/p-on'), record));
    await assertFails(updateDoc(doc(as('regasst1'), 'uhpab_publishes/p-on'), { students: 2 }));
  });

  it('the queue accepts a proposal of each new kind from an assistant', async () => {
    for (const type of ['uhpab.sittingSave', 'uhpab.sittingCorrect', 'uhpab.registrationSave']) {
      await assertSucceeds(setDoc(doc(as('regasst1'), `pending_actions/${type.replace('.', '-')}`), {
        senior: 'registrar', type, target: 'uhpab_attempts', summary: 'UHPAB sitting: Anatomy',
        payload: { personId: 'pers1', admissionNumber: key, attempt: { subjectId: 'anatomy' } },
        requestedBy: 'regasst1', requestedByName: 'RegAsst',
        status: 'pending', reason: '', createdAt: serverTimestamp(),
        decidedBy: null, decidedAt: null,
      }));
    }
  });

  it('the Registrar, assistants and Principal read a registration; none is deleted', async () => {
    const path = regPath();
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), path)));
    }
    for (const uid of ['bursar1', 'askari1', 'tutor1']) {
      await assertFails(getDoc(doc(as(uid), path)));
    }
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), path)));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });

  it('an entry belongs to the person whose ledger it is in, and the person must exist', async () => {
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')),
      sitting({ sitting: 2, attempt: 2, personId: 'someoneelse' })));
    const { personId, ...noPerson } = sitting({ sitting: 2, attempt: 2 });
    await assertFails(setDoc(doc(r, sittingPath('anatomy_2')), noPerson));
    await assertFails(setDoc(doc(r, 'uhpab_attempts/ghost/sittings/anatomy_1'),
      sitting({ personId: 'ghost' })));
  });

  it('a registration names its semester, and each semester is kept', async () => {
    const r = as('registrar1');
    await assertSucceeds(setDoc(doc(r, regPath('2027-01-11')),
      registration({ semesterKey: '2027-01-11' })));
    // The earlier semester is still there.
    await assertSucceeds(getDoc(doc(r, regPath())));
    await assertFails(setDoc(doc(r, regPath('2027-01-11')), registration()));
    await assertFails(setDoc(doc(r, regPath('january')), registration({ semesterKey: 'january' })));
    const { semesterKey: _drop, ...noKey } = registration();
    await assertFails(setDoc(doc(r, regPath()), noKey));
  });
});
