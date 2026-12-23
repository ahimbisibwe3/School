'use strict';

const path = require('path');
const assert = require('assert');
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
  query,
  where,
  deleteField,
} = require('firebase/firestore');
const {
  subject,
  newStaff,
  newPost,
  newTimetable,
  as,
  anon,
} = require('./_helpers');

describe('attendance', () => {
  const record = (uid, units) => ({ admissionNumber: 'ABC/1', units, updatedBy: uid, updatedAt: serverTimestamp() });
  const set = (uid, id, value) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'), record(uid, { [id]: value }), {
      mergeFields: ['admissionNumber', `units.${id}`, 'updatedBy', 'updatedAt'],
    });
  const unit = { subjectName: 'CN 111', year: 1, semester: 1, percent: 90 };
  // What the app asks for: everyone with a record in one course unit.
  const inUnit = (db, id) =>
    getDocs(query(collection(db, 'student_attendance'), where(`units.${id}.year`, '>', 0)));

  it('the registrar records and removes one course unit at a time', async () => {
    await assertSucceeds(set('registrar1', 's1', unit));
    await assertSucceeds(set('registrar1', 's2', unit));
    assert.strictEqual((await inUnit(as('registrar1'), 's1')).size, 1);
    await assertSucceeds(set('registrar1', 's1', deleteField()));
    assert.strictEqual((await inUnit(as('registrar1'), 's1')).size, 0);
    assert.strictEqual((await inUnit(as('principal1'), 's2')).size, 1);
  });

  it('only the registrar writes', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(set(uid, 's1', unit));
    }
    await assertFails(setDoc(doc(anon(), 'student_attendance/ABC_1'), record('x', {})));
  });

  it('staff open it by key; only staff search; nothing is deleted', async () => {
    await assertSucceeds(set('registrar1', 's1', unit));
    await assertFails(getDoc(doc(anon(), 'student_attendance/ABC_1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'student_attendance/ABC_1')));
    await assertFails(inUnit(anon(), 's1'));
    await assertFails(inUnit(as('tutor1'), 's1'));
    await assertFails(inUnit(as('bursar1'), 's1'));
    await assertFails(deleteDoc(doc(as('registrar1'), 'student_attendance/ABC_1')));
  });
});

describe('result slip and transcript template', () => {
  const template = (uid, extra = {}) => ({
    schoolName: 'CONFIGSCH', motto: '', address: '', contact: '', accreditation: '', slipTitle: 'Slip',
    transcriptTitle: 'Transcript', signatory1: 'Registrar', signatory2: 'Principal', footer: '',
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const path = 'settings/documents';

  it('the registrar edits it and the principal level reads it', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), path), template('registrar1')));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('deputy1'), path)));
  });

  it('nobody else edits it, and strangers do not read it', async () => {
    for (const uid of ['principal1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), path), template(uid)));
    }
    await assertFails(getDoc(doc(anon(), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
  });

  it('rejects long, missing or extra fields and deletion', async () => {
    const write = (data) => setDoc(doc(as('registrar1'), path), data);
    await assertFails(write(template('registrar1', { footer: 'x'.repeat(201) })));
    await assertFails(write(template('registrar1', { address: 5 })));
    await assertFails(write(template('registrar1', { logo: 'x' })));
    const { footer, ...missing } = template('registrar1');
    await assertFails(write(missing));
    await assertSucceeds(write(template('registrar1')));
    await assertFails(deleteDoc(doc(as('registrar1'), path)));
  });
});

describe('saved class tuition', () => {
  const saved = (uid, extra = {}) => ({
    programType: 'certificateNursing', year: 1, semester: 2, tuition: 1500000,
    updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
  });
  const path = 'class_tuition/certificateNursing_Y1S2';

  it('the bursar saves and edits it; the principal level reads it', async () => {
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1', { tuition: 1600000 })));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('deputy1'), path)));
  });

  it('nobody else saves it, and strangers do not read it', async () => {
    for (const uid of ['principal1', 'deputy1', 'registrar1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), path), saved(uid)));
    }
    for (const db of [anon(), as('registrar1'), as('tutor1')]) {
      await assertFails(getDoc(doc(db, path)));
    }
  });

  it('rejects bad amounts, a wrong id, extra fields and deletion', async () => {
    for (const bad of [{ tuition: 0 }, { tuition: '1' }, { tuition: 1000000001 },
      { year: 2 }, { programType: 'law' }, { note: 'x' }]) {
      await assertFails(setDoc(doc(as('bursar1'), path), saved('bursar1', bad)));
    }
    await assertSucceeds(setDoc(doc(as('bursar1'), path), saved('bursar1')));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
  });
});

describe('roles for custom-position staff', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const give = (uid, target, roles) =>
    updateDoc(doc(as(uid), `staff/${target}`), { roles, ...stamp(uid) });

  it('the principal and deputy assign and revoke roles on custom staff', async () => {
    for (const uid of ['principal1', 'deputy1']) {
      await assertSucceeds(give(uid, 'askari1', ['registrarAssistant', 'publisher']));
      await assertSucceeds(give(uid, 'askari1', []));
    }
  });

  it('nobody else assigns roles, and nobody assigns their own', async () => {
    for (const uid of ['registrar1', 'bursar1', 'tutor1', 'regasst1', 'askari1']) {
      await assertFails(give(uid, 'askari1', ['publisher']));
    }
    await assertFails(setDoc(doc(anon(), 'staff/askari1'), { roles: ['publisher'] }, { merge: true }));
  });

  it('roles come only from the catalogue, at most three, no repeats', async () => {
    await assertFails(give('principal1', 'askari1', ['principal']));
    await assertFails(give('principal1', 'askari1', ['registrar']));
    await assertFails(give('principal1', 'askari1', ['deputyPrincipal']));
    await assertFails(give('principal1', 'askari1', ['publisher', 'publisher']));
    await assertFails(give('principal1', 'askari1', ['publisher', 'registrarAssistant', 'bursarAssistant', 'x']));
    await assertFails(give('principal1', 'askari1', 'publisher'));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/askari1'), { roles: ['publisher'], status: 'suspended', ...stamp('principal1') }));
  });

  it('built-in accounts take no roles', async () => {
    for (const target of ['registrar1', 'bursar1', 'deputy1', 'principal1']) {
      await assertFails(give('principal1', target, ['publisher']));
    }
  });

  it('the Principal can no longer create a custom account by hand, with or without roles', async () => {
    const rec = { ...newStaff('principal1', 'staffMember'), position: 'Askari' };
    await assertFails(setDoc(doc(as('principal1'), 'staff/new1'), rec));
    await assertFails(setDoc(doc(as('principal1'), 'staff/new2'), { ...rec, roles: ['publisher'] }));
  });

  it('a custom member reads their own record, including roles', async () => {
    const snap = await assertSucceeds(getDoc(doc(as('regasst1'), 'staff/regasst1')));
    assert.deepStrictEqual(snap.data().roles, ['registrarAssistant']);
  });
});

describe('Registrar assistant (day-to-day work only)', () => {
  const unit = { subjectName: 'CN 111', year: 1, semester: 1, percent: 90 };
  const attendance = (uid) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'),
      { admissionNumber: 'ABC/1', units: { s1: unit }, updatedBy: uid, updatedAt: serverTimestamp() },
      { mergeFields: ['admissionNumber', 'units.s1', 'updatedBy', 'updatedAt'] });

  it('records attendance and reads coursework', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'coursework/c1')));
  });

  it('cannot do the senior Registrar\'s work', async () => {
    const db = as('regasst1');
    await assertFails(getDoc(doc(db, 'settings/documents')));
    // Deleting a subject is no longer senior-only: an assistant may while
    // Auto-verify is on (Phase 5, last batch); it still cannot read Trash.
    await assertSucceeds(deleteDoc(doc(db, 'subjects/s1')));
    await assertFails(getDocs(collection(db, 'trash')));
  });

  it('has no Bursar powers and no staff management', async () => {
    const db = as('regasst1');
    await assertFails(getDoc(doc(db, 'fee_numbers/PN12345')));
    await assertFails(getDoc(doc(db, 'student_fees/x')));
    await assertFails(getDocs(collection(db, 'staff')));
  });

  it('a suspended assistant and a member without the role get nothing', async () => {
    await assertFails(attendance('regasst2'));
    await assertFails(attendance('askari1'));
    await assertFails(attendance('publisher1'));
  });

  it('losing the role takes effect at once', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/regasst1'), { roles: [], updatedBy: 'principal1', updatedAt: serverTimestamp() }));
    await assertFails(attendance('regasst1'));
  });
});

describe('Bursar assistant (day-to-day work only)', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });

  it('reads fee records and saved tuition', async () => {
    const db = as('bursarasst1');
    await assertSucceeds(getDoc(doc(db, 'fee_numbers/PN12345')));
    await assertSucceeds(getDoc(doc(db, 'student_fees/x')));
    await assertSucceeds(getDoc(doc(db, 'class_tuition/certificateNursing_Y1S2')));
    await assertSucceeds(getDoc(doc(db, 'result_clearance/k1')));
  });

  it('cannot set the fee structure or clear results (senior only)', async () => {
    const db = as('bursarasst1');
    await assertFails(setDoc(doc(db, 'class_tuition/certificateNursing_Y1S2'), {
      programType: 'certificateNursing', year: 1, semester: 2, tuition: 1500000, ...stamp('bursarasst1'),
    }));
    await assertFails(setDoc(doc(db, 'result_clearance/k1'), { cleared: true, ...stamp('bursarasst1') }));
  });

  it('has no Registrar powers', async () => {
    const db = as('bursarasst1');
    await assertFails(setDoc(doc(db, 'timetables/x'), newTimetable('bursarasst1')));
    await assertFails(getDoc(doc(db, 'coursework/c1')));
    await assertFails(getDoc(doc(as('regasst1'), 'fee_numbers/PN12345')));
  });
});

describe('Publisher role', () => {
  it('posts announcements directly, under their real role and name', async () => {
    await assertSucceeds(setDoc(doc(as('publisher1'), 'public_posts/pr1'),
      newPost('publisher1', 'Publisher', 'staffMember', 'published')));
  });

  it('everyone on staff posts now, so the role changes nothing', async () => {
    await assertSucceeds(setDoc(doc(as('askari1'), 'public_posts/pr2'),
      newPost('askari1', 'Askari', 'staffMember', 'published')));
    await assertSucceeds(setDoc(doc(as('regasst1'), 'public_posts/pr3'),
      newPost('regasst1', 'RegAsst', 'staffMember', 'published')));
  });
});
