'use strict';

const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
  deleteField,
  arrayUnion,
  arrayRemove,
} = require('firebase/firestore');
const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('coursework and published results', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const marks = { practical: 8, assignments: 4, tests: 4.5, clinical: 7, recordBook: 6 };
  const draft = (uid, extra = {}) => ({
    admissionNumber: 'ABC/1', subjectId: 's1', subjectName: 'CN 111 Anatomy', programType: 'certificateNursing',
    year: 1, semester: 1, marks, published: false, pendingChanges: false, ...stamp(uid), ...extra,
  });
  const result = (uid, subjects) => ({ admissionNumber: 'ABC/1', subjects, ...stamp(uid) });
  // What the app does: replace one course unit and keep the others.
  const setUnit = (db, id, value) =>
    setDoc(doc(db, 'student_results/ABC_1'), result('registrar1', { [id]: value }), {
      mergeFields: ['admissionNumber', `subjects.${id}`, 'updatedBy', 'updatedAt'],
    });

  it('the registrar saves drafts, complete or not', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1', { marks: { tests: 3 } })));
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'coursework'), where('subjectId', '==', 's1'))));
    await assertSucceeds(getDoc(doc(as('principal1'), 'coursework/s1_ABC_1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'coursework/s1_ABC_1')));
  });

  it('a record with the Registrar\'s own parts is accepted and checked for shape', async () => {
    const own = { components: [{ key: 'test', label: 'Test', max: 100 }], passPercent: 55, percent: 61.5, grade: 'C' };
    const db = as('registrar1');
    await assertSucceeds(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, passPercent: 0 })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, components: [] })));
    await assertFails(setDoc(doc(db, 'coursework/s1_ABC_1'), draft('registrar1', { marks: { test: 61.5 }, ...own, grade: 5 })));
  });

  it('marks outside their weight are rejected', async () => {
    for (const bad of [{ tests: 6 }, { practical: 11 }, { clinical: -1 }, { recordBook: '5' }, { exam: 3 }]) {
      await assertFails(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1', { marks: bad })));
    }
  });

  it('only the registrar writes coursework and results', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'coursework/s1_ABC_1'), draft(uid)));
      await assertFails(setDoc(doc(as(uid), 'student_results/ABC_1'), result(uid, {})));
    }
    await assertFails(setDoc(doc(anon(), 'student_results/ABC_1'), result('x', {})));
  });

  it('drafts are hidden from students, tutors and the bursar', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertFails(getDoc(doc(anon(), 'coursework/s1_ABC_1')));
    await assertFails(getDoc(doc(as('tutor1'), 'coursework/s1_ABC_1')));
    await assertFails(getDoc(doc(as('bursar1'), 'coursework/s1_ABC_1')));
    await assertFails(getDocs(query(collection(anon(), 'coursework'), where('admissionNumber', '==', 'ABC/1'))));
  });

  it('staff open results by key but nobody lists them', async () => {
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_results/NOTHING_YET')));
    await assertSucceeds(setUnit(as('registrar1'), 's1', { marks }));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_results/ABC_1')));
    await assertFails(getDoc(doc(anon(), 'student_results/ABC_1')));
    await assertFails(getDocs(collection(anon(), 'student_results')));
    await assertFails(getDocs(collection(as('registrar1'), 'student_results')));
  });

  it('publishing and recalling one unit leaves the others', async () => {
    const db = as('registrar1');
    await assertSucceeds(setUnit(db, 's1', { marks }));
    await assertSucceeds(setUnit(db, 's2', { marks }));
    await assertSucceeds(setUnit(db, 's1', deleteField()));
    const saved = (await getDoc(doc(as('registrar1'), 'student_results/ABC_1'))).data();
    assert.deepStrictEqual(Object.keys(saved.subjects), ['s2']);
  });

  it('nothing can be deleted', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'coursework/s1_ABC_1'), draft('registrar1')));
    await assertSucceeds(setUnit(as('registrar1'), 's1', { marks }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'coursework/s1_ABC_1')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_results/ABC_1')));
  });
});

describe('UHPAB results and the Bursar\'s permission', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const results = (uid) => ({ admissionNumber: 'ABC/1', units: {}, documents: {}, ...stamp(uid) });
  const clearance = (uid, allowed = true) => ({ admissionNumber: 'ABC/1', allowed, ...stamp(uid) });

  it('the registrar writes results; principal level reads them', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'), results('registrar1')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'uhpab_results/ABC_1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'uhpab_results/ABC_1')));
    for (const uid of ['principal1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'uhpab_results/ABC_1'), results(uid)));
    }
  });

  it('an assistant publishes a mark only while Auto-verify is on', async () => {
    const withList = (uid, list) => ({ ...results(uid), units: { anatomy: { mark: 60 } }, publishedUnits: list });
    const publish = (uid, subject) => setDoc(doc(as(uid), 'uhpab_results/ABC_1'),
      { ...stamp(uid), publishedUnits: arrayUnion(subject) }, { merge: true });
    await assertSucceeds(setDoc(doc(as('regasst1'), 'uhpab_results/ABC_1'), withList('regasst1', [])));
    await assertSucceeds(publish('regasst1', 'anatomy'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar: false });
    });
    await assertFails(publish('regasst1', 'chem'));
    await assertSucceeds(publish('registrar1', 'chem'));
  });

  it('anyone who may write results can take a subject off publishedUnits, as a new draft does', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'),
      { ...results('registrar1'), units: { anatomy: { mark: 60 } }, publishedUnits: ['anatomy', 'chem'] }));
    await assertSucceeds(setDoc(doc(as('regasst1'), 'uhpab_results/ABC_1'),
      { ...stamp('regasst1'), publishedUnits: arrayRemove('anatomy') }, { merge: true }));
    const saved = (await getDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'))).data();
    assert.deepStrictEqual(saved.publishedUnits, ['chem']);
    // Not a list of subjects: refused.
    await assertFails(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'),
      { ...stamp('registrar1'), publishedUnits: 'anatomy' }, { merge: true }));
  });

  it('students, tutors and the bursar cannot read results, or get round the Worker', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'), results('registrar1')));
    for (const db of [anon(), as('tutor1'), as('bursar1')]) {
      await assertFails(getDoc(doc(db, 'uhpab_results/ABC_1')));
    }
  });

  it('only the bursar allows viewing', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), 'result_clearance/ABC_1'), clearance('bursar1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), 'result_clearance/ABC_1'), clearance('bursar1', false)));
    // A Bursar assistant too, while the senior's Auto-verify is on.
    await assertSucceeds(setDoc(doc(as('bursarasst1'), 'result_clearance/ABC_1'), clearance('bursarasst1')));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { bursar: false });
    });
    await assertFails(setDoc(doc(as('bursarasst1'), 'result_clearance/ABC_1'), clearance('bursarasst1', false)));
    await assertFails(setDoc(doc(as('regasst1'), 'result_clearance/ABC_1'), clearance('regasst1')));
    await assertFails(setDoc(doc(as('askari1'), 'result_clearance/ABC_1'), clearance('askari1')));
    await assertSucceeds(getDocs(collection(as('bursar1'), 'result_clearance')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'result_clearance/ABC_1')));
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), 'result_clearance/ABC_1'), clearance(uid)));
    }
    await assertFails(setDoc(doc(anon(), 'result_clearance/ABC_1'), clearance('x')));
    await assertFails(getDoc(doc(anon(), 'result_clearance/ABC_1')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'result_clearance/ABC_1')));
  });
});

describe('disciplinary cases', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const fields = { date: '2026-11-28', offence: 'Late', action: '', status: 'open' };
  const record = (uid, extra = {}) => ({ admissionNumber: 'ABC/1', ...fields, visible: false, ...stamp(uid), ...extra });
  // What the app does: one batch that saves the case and shows or hides it.
  const save = (uid, visible, id = 'c1') => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, `discipline_cases/${id}`), record(uid, { visible }));
    batch.set(
      doc(db, 'student_discipline/ABC_1'),
      { admissionNumber: 'ABC/1', cases: { [id]: visible ? fields : deleteField() }, ...stamp(uid) },
      { mergeFields: ['admissionNumber', `cases.${id}`, 'updatedBy', 'updatedAt'] },
    );
    return batch.commit();
  };
  const shown = async () =>
    Object.keys((await getDoc(doc(as('registrar1'), 'student_discipline/ABC_1'))).data().cases || {});

  it('the registrar records cases; the principal and deputy only read them', async () => {
    await assertSucceeds(save('registrar1', false));
    for (const uid of ['principal1', 'deputy1']) {
      await assertFails(save(uid, false, uid));
      await assertSucceeds(getDocs(query(collection(as(uid), 'discipline_cases'), where('admissionNumber', '==', 'ABC/1'))));
    }
  });

  it('nobody else records or reads them', async () => {
    await assertSucceeds(save('registrar1', false));
    for (const uid of ['bursar1', 'tutor1', 'registrar2', 'deputy2', 'askari1']) {
      await assertFails(save(uid, true, 'c2'));
      await assertFails(getDoc(doc(as(uid), 'discipline_cases/c1')));
    }
    await assertFails(getDoc(doc(anon(), 'discipline_cases/c1')));
    await assertFails(setDoc(doc(anon(), 'student_discipline/ABC_1'), { admissionNumber: 'ABC/1', cases: {}, ...stamp('x') }));
  });

  it('a student sees a case only while it is visible', async () => {
    await assertSucceeds(save('registrar1', true, 'c1'));
    await assertSucceeds(save('registrar1', false, 'c2'));
    assert.deepStrictEqual(await shown(), ['c1']);
    await assertSucceeds(save('registrar1', false, 'c1'));
    assert.deepStrictEqual(await shown(), []);
    await assertFails(getDocs(collection(anon(), 'student_discipline')));
  });

  it('rejects bad fields, moving a case and deleting', async () => {
    await assertSucceeds(save('registrar1', false));
    const write = (extra) => setDoc(doc(as('registrar1'), 'discipline_cases/c1'), record('registrar1', extra));
    for (const bad of [{ offence: '' }, { offence: 'x'.repeat(501) }, { status: 'gone' },
      { date: 'yesterday' }, { admissionNumber: 'OTHER/2' }, { extra: 1 }]) {
      await assertFails(write(bad));
    }
    await assertFails(deleteDoc(doc(as('principal1'), 'discipline_cases/c1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'student_discipline/ABC_1')));
  });
});

describe('clinical placements', () => {
  const path = (id) => `student_placements/ABC_1/items/${id}`;
  const item = (uid, id, value) =>
    setDoc(doc(as(uid), path(id)), { admissionNumber: 'ABC/1', ...value, updatedBy: uid, updatedAt: serverTimestamp() });
  const place = { hospital: 'Mulago', activities: 'Rounds', experience: 'Triage', startDate: '2026-12-01', endDate: '2026-12-14' };

  const calendar = { startsOn: '2026-08-03', endsOn: '2026-12-18', nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28' };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/semester'), calendar);
    });
  });

  it('the registrar adds, changes and removes one placement at a time', async () => {
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertSucceeds(item('registrar1', 'p2', place));
    await assertSucceeds(item('registrar1', 'p1', { ...place, hospital: 'Kawempe' }));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), path('p1'))));
    const left = await getDocs(collection(as('registrar1'), 'student_placements/ABC_1/items'));
    assert.deepStrictEqual(left.docs.map((d) => d.id), ['p2']);
  });

  it('a placement lies inside one semester: this one or the next, edges included', async () => {
    await assertSucceeds(item('registrar1', 'p1', { ...place, startDate: '2026-08-03', endDate: '2026-12-18' }));
    await assertSucceeds(item('registrar1', 'p2', { ...place, startDate: '2027-01-11', endDate: '2027-03-01' }));
  });

  it('not before, after or across the semesters, nor through the break', async () => {
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-07-01', endDate: '2026-09-01' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-01', endDate: '2026-12-30' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-20', endDate: '2027-01-05' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2027-05-01', endDate: '2027-06-30' }));
    await assertFails(item('registrar1', 'p1', { ...place, startDate: '2026-12-01', endDate: '2027-02-01' }));
  });

  it('no placement while the semester dates are not set, or only this semester is', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/semester'), { startsOn: '2026-08-03', endsOn: '2026-12-18', nextStartsOn: null, nextEndsOn: null });
    });
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(item('registrar1', 'p2', { ...place, startDate: '2027-02-01', endDate: '2027-03-01' }));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'settings/semester'));
    });
    await assertFails(item('registrar1', 'p3', place));
  });

  it('a placement may last one day but never end before it starts', async () => {
    await assertSucceeds(item('registrar1', 'p1', { ...place, startDate: '2026-12-05', endDate: '2026-12-05' }));
    await assertFails(item('registrar1', 'p2', { ...place, startDate: '2026-12-14', endDate: '2026-12-01' }));
    await assertFails(item('registrar1', 'p1', { ...place, endDate: '2026-11-30' }));
  });

  it('dates must be real-looking days and the hospital named', async () => {
    await assertFails(item('registrar1', 'p1', { ...place, startDate: 'soon' }));
    await assertFails(item('registrar1', 'p1', { ...place, endDate: '' }));
    await assertFails(item('registrar1', 'p1', { ...place, hospital: '' }));
    await assertFails(item('registrar1', 'p1', { ...place, extra: 1 }));
  });

  it('only the registrar writes', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(item(uid, 'p1', place));
    }
    await assertFails(setDoc(doc(anon(), path('p1')), { admissionNumber: 'x' }));
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(deleteDoc(doc(as('principal1'), path('p1'))));
  });

  it('the old map on the key document is no longer written', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'student_placements/ABC_1'), {
      admissionNumber: 'ABC/1', placements: {}, updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_placements/ABC_1')));
  });

  it('read by staff, not by the public', async () => {
    await assertSucceeds(item('registrar1', 'p1', place));
    await assertFails(getDoc(doc(anon(), path('p1'))));
    await assertSucceeds(getDoc(doc(as('registrar1'), path('p1'))));
    await assertSucceeds(getDoc(doc(as('principal1'), path('p1'))));
    await assertFails(getDocs(collection(anon(), 'student_placements/ABC_1/items')));
    await assertFails(getDocs(collection(anon(), 'student_placements')));
  });
});

describe('coursework settings', () => {
  const path = 'settings/coursework';
  const saved = (uid, extra = {}) => ({
    passPercent: 50,
    bands: [{ grade: 'F', min: 0 }, { grade: 'A+', min: 90 }],
    defaultComponents: [{ key: 'coursework', label: 'Coursework', max: 100 }],
    subjectComponents: {},
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });

  it('the registrar edits them; records staff and active tutors read them', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), path), saved('registrar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), path), saved('registrar1', { passPercent: 55 })));
    await assertSucceeds(getDoc(doc(as('registrar1'), path)));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('tutor1'), path)));
  });

  it('nobody else edits them, and strangers do not read them', async () => {
    for (const uid of ['principal1', 'bursar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), saved(uid)));
    }
    await assertFails(getDoc(doc(as('bursar1'), path)));
    await assertFails(getDoc(doc(anon(), path)));
  });

  it('rejects a bad pass mark, empty parts, extra fields and deletion', async () => {
    const write = (extra) => setDoc(doc(as('registrar1'), path), saved('registrar1', extra));
    await assertFails(write({ passPercent: 0 }));
    await assertFails(write({ passPercent: 101 }));
    await assertFails(write({ bands: [] }));
    await assertFails(write({ defaultComponents: [] }));
    await assertFails(write({ extra: 1 }));
    await assertSucceeds(write({}));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });
});

describe('tutor coursework marks', () => {
  const sheetPath = 'coursework_sheets/s1_34';
  const markPath = 'tutor_marks/s1_KSNM_2026_001';
  const sheet = (uid, extra = {}) => ({
    subjectId: 's1', subjectName: 'Anatomy', programType: 'certificateNursing',
    year: 1, semester: 1, setNumber: 34, setKey: '34',
    roster: [{ admissionNumber: 'KSNM/2026/001', name: 'A' }],
    admissionNumbers: ['KSNM/2026/001'],
    components: [{ key: 'test', label: 'Test', max: 100 }],
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const mark = (uid, extra = {}) => ({
    admissionNumber: 'KSNM/2026/001', subjectId: 's1', sheet: 's1_34',
    tutorId: uid, marks: { test: 60 }, status: 'draft', note: '',
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const seed = async (status, note = '') => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, sheetPath), sheet('registrar1', { updatedAt: new Date() }));
      if (status) {
        await setDoc(doc(db, markPath), mark('tutor1', { status, note, updatedAt: new Date() }));
      }
    });
  };

  it('the registrar builds a sheet; others cannot, and the id must match', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), sheetPath), sheet('registrar1')));
    await assertFails(setDoc(doc(as('registrar1'), 'coursework_sheets/wrong'), sheet('registrar1')));
    await assertFails(setDoc(doc(as('tutor1'), sheetPath), sheet('tutor1')));
    await assertSucceeds(getDoc(doc(as('principal1'), sheetPath)));
  });

  it('only a tutor assigned to the subject reads its sheet', async () => {
    await seed(null);
    await assertSucceeds(getDoc(doc(as('tutor1'), sheetPath)));
    await assertFails(getDoc(doc(as('tutor3'), sheetPath)));
    await assertFails(getDoc(doc(as('bursar1'), sheetPath)));
  });

  it('an assigned tutor saves a draft for a student on the sheet', async () => {
    await seed(null);
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath), mark('tutor1')));
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { status: 'submitted' })));
  });

  it('a tutor cannot mark another subject, an unlisted student or in another name', async () => {
    await seed(null);
    await assertFails(setDoc(doc(as('tutor3'), markPath), mark('tutor3')));
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor2')));
    await assertFails(setDoc(doc(as('tutor1'), 'tutor_marks/s1_KSNM_2026_999'),
      mark('tutor1', { admissionNumber: 'KSNM/2026/999' })));
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { status: 'accepted' })));
  });

  it('a submitted mark is locked for the tutor until it is sent back', async () => {
    await seed('submitted');
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { marks: { test: 99 } })));
    await seed('returned', 'Recheck');
    await assertFails(setDoc(doc(as('tutor1'), markPath), mark('tutor1', { note: '' })));
    await assertSucceeds(setDoc(doc(as('tutor1'), markPath),
      mark('tutor1', { marks: { test: 70 }, status: 'submitted', note: 'Recheck' })));
  });

  it('the registrar tells a tutor marks were sent back; a tutor cannot', async () => {
    const notice = (uid, to) => ({
      toUid: to, kind: 'marks_returned', title: 'Marks sent back', body: 'Recheck',
      fromUid: uid, fromName: 'R', sensitive: false, createdAt: serverTimestamp(), readAt: null,
    });
    await assertSucceeds(setDoc(doc(as('registrar1'), 'notices/mr1'), notice('registrar1', 'tutor1')));
    await assertFails(setDoc(doc(as('tutor1'), 'notices/mr2'), notice('tutor1', 'registrar1')));
    await assertFails(setDoc(doc(as('principal1'), 'notices/mr3'), notice('principal1', 'tutor1')));
  });

  it('the registrar sends marks back with a note, corrects them and logs the edit', async () => {
    await seed('submitted');
    await assertSucceeds(setDoc(doc(as('registrar1'), markPath),
      mark('registrar1', { tutorId: 'tutor1', status: 'returned', note: 'Recheck' })));
    await assertSucceeds(setDoc(doc(as('registrar1'), `${markPath}/edits/e1`), {
      before: { test: 60 }, after: { test: 65 }, reason: 'Added up wrongly',
      updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(as('registrar1'), `${markPath}/edits/e2`), {
      before: {}, after: {}, reason: '', updatedBy: 'registrar1', updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(as('tutor1'), `${markPath}/edits/e3`), {
      before: {}, after: {}, reason: 'Because', updatedBy: 'tutor1', updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as('principal1'), `${markPath}/edits/e1`)));
    await assertFails(deleteDoc(doc(as('registrar1'), markPath)));
  });
});
