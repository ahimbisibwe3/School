'use strict';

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
} = require('firebase/firestore');
const {
  env,
  newStaff,
  numberKey,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('closing registration (Plan 2, phase 1)', () => {
  const asUser = (uid) =>
    env.authenticatedContext(uid, { email: `${uid}@example.com` }).firestore();
  const regRef = (db) => doc(db, 'system/registration');
  const sw = (uid, open = false, extra = {}) => ({
    open, changedBy: uid, changedAt: serverTimestamp(), ...extra,
  });
  const close = async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'system/registration'), {
        open: false, changedBy: 'principal1', changedAt: new Date(),
      });
    });
  };
  const tutor = { name: 'New Tutor', email: 'newtutor@example.com', status: 'pending' };
  const application = (uid) => ({
    name: 'Mary Matron', email: `${uid}@example.com`, phone: '0700000000',
    position: 'Matron', description: '', isOther: false, status: 'pending',
    verified: false, createdAt: serverTimestamp(),
  });

  it('only the principal or deputy close and reopen it', async () => {
    await assertSucceeds(setDoc(regRef(as('principal1')), sw('principal1')));
    await assertSucceeds(setDoc(regRef(as('deputy1')), sw('deputy1', true)));
    for (const uid of ['registrar1', 'bursar1', 'tutor1', 'director1', 'regasst1', 'deputy2']) {
      await assertFails(setDoc(regRef(as(uid)), sw(uid)));
    }
    await assertFails(setDoc(regRef(anon()), sw('principal1')));
  });

  it('the switch must be well formed, and cannot be deleted', async () => {
    const db = as('principal1');
    await assertFails(setDoc(regRef(db), sw('principal1', 'no')));
    await assertFails(setDoc(regRef(db), sw('deputy1')));
    await assertFails(setDoc(regRef(db), sw('principal1', false, { changedAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(regRef(db), sw('principal1', false, { note: 'x' })));
    await assertSucceeds(setDoc(regRef(db), sw('principal1')));
    await assertFails(deleteDoc(regRef(db)));
  });

  it('anyone can read the switch, but nobody can list system', async () => {
    await close();
    await assertSucceeds(getDoc(regRef(anon())));
    await assertFails(getDocs(collection(anon(), 'system')));
  });

  it('open by default: tutors and staff can register', async () => {
    await assertSucceeds(setDoc(doc(asUser('newtutor'), 'tutors/newtutor'), tutor));
    await assertSucceeds(setDoc(doc(asUser('applicant1'), 'staff_applications/applicant1'), application('applicant1')));
  });

  it('closed: no new tutor and no new staff application', async () => {
    await close();
    await assertFails(setDoc(doc(asUser('newtutor'), 'tutors/newtutor'), tutor));
    await assertFails(setDoc(doc(asUser('applicant1'), 'staff_applications/applicant1'), application('applicant1')));
  });

  it('closed: the principal still adds the deputy, registrar and bursar', async () => {
    await close();
    await assertSucceeds(setDoc(doc(as('principal1'), 'staff/newreg'), newStaff('principal1', 'registrar')));
  });

  it('reopened: registration works again', async () => {
    await close();
    await assertSucceeds(setDoc(regRef(as('deputy1')), sw('deputy1', true)));
    await assertSucceeds(setDoc(doc(asUser('newtutor'), 'tutors/newtutor'), tutor));
  });
});

describe('the Principal\'s Auto-verify and the Deputy', () => {
  const turn = (by, on) => setDoc(doc(as(by), 'settings/autoVerify'),
    { principal: on, updatedBy: by, updatedAt: serverTimestamp() }, { merge: true });
  const suspend = (by) => updateDoc(doc(as(by), 'staff/bursar1'),
    { status: 'suspended', updatedBy: by, updatedAt: serverTimestamp() });
  const request = (by, senior = 'principal') => setDoc(doc(as(by), 'pending_actions/dep1'), {
    senior, type: 'staff.status', target: 'bursar1', summary: 'Suspend Bursar',
    payload: { staffId: 'bursar1', status: 'suspended' }, requestedBy: by,
    requestedByName: 'Deputy', status: 'pending', reason: '',
    createdAt: serverTimestamp(), decidedBy: null, decidedAt: null,
  });

  it('only the Principal sets the switch', async () => {
    await assertFails(turn('deputy1', false));
    await assertFails(turn('registrar1', false));
    await assertSucceeds(turn('principal1', false));
  });

  it('on by default: the Deputy writes directly', async () => {
    await assertSucceeds(suspend('deputy1'));
  });

  it('off: the Deputy cannot write, the Principal still can', async () => {
    await assertSucceeds(turn('principal1', false));
    await assertFails(suspend('deputy1'));
    await assertFails(updateDoc(doc(as('deputy1'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertFails(setDoc(doc(as('deputy1'), 'system/registration'),
      { open: false, changedBy: 'deputy1', changedAt: serverTimestamp() }));
    await assertSucceeds(getDocs(collection(as('deputy1'), 'staff')));
    await assertSucceeds(suspend('principal1'));
  });
});

describe('Phase 5, students: the Registrar\'s assistants', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const OLD_NUMBER = 'ADM-JULY26-CN-009';
  const NEW_NUMBER = 'ADM-JAN27-CN-004';
  const person = 'pers1';
  const newIntake = (label = 'JAN28') => ({
    label, admissionOpen: true, uhpabVerified: false, sets: {},
    createdBy: 'regasst1', createdAt: serverTimestamp(),
  });
  const admit = (extra = {}) => ({
    personId: 'a1', studentNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', setNumber: 15, ...extra,
  });
  const reentry = () => ({
    personId: person, reentryOf: person, studentNumber: NEW_NUMBER,
    name: 'Stu', status: 'active', intake: 'JAN27', setNumber: 15.5,
    programType: 'certificateNursing', year: 1, semester: 1,
  });
  const bio = (uid) => ({
    dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
    primarySchool: 'P', secondarySchool: 'S', ...stamp(uid),
  });
  const movement = (uid) => ({
    kind: 'pushback', personId: person, studentName: 'Stu', fromNumber: OLD_NUMBER,
    toNumber: NEW_NUMBER, fromSet: 15, toSet: 15.5, toYear: 1, toSemester: 1,
    reason: 'Papers failed.', createdBy: uid, createdAt: serverTimestamp(),
  });
  // One batch, as the app does it.
  const reenter = (uid) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'students/n1'), reentry());
    batch.set(doc(db, `student_numbers/${numberKey(NEW_NUMBER)}`), { studentNumber: NEW_NUMBER, studentId: 'n1' });
    batch.set(doc(db, `student_bio/N_${NEW_NUMBER}`), bio(uid));
    batch.update(doc(db, `students/${person}`), { status: 'archived', movedTo: NEW_NUMBER, movedToId: 'n1' });
    batch.set(doc(db, `student_movements/${person}/events/m1`), movement(uid));
    return batch.commit();
  };
  const formats = (uid) => setDoc(doc(as(uid), 'settings/studentNumber'), { formats: ['##-@@@'], ...stamp(uid) });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'intakes/JULY26'), { label: 'JULY26', admissionOpen: true, uhpabVerified: false, sets: {} });
      await setDoc(doc(db, 'intakes/JAN27'), { label: 'JAN27', admissionOpen: false, uhpabVerified: true, sets: { certificate: 16 } });
      await setDoc(doc(db, `students/${person}`), { personId: person, studentNumber: OLD_NUMBER, name: 'Stu', programType: 'certificateNursing', status: 'pushedBack', intake: 'JULY26', setNumber: 15 });
    });
  });

  it('an assistant opens an intake, closes admission, types the sets and verifies, while Auto-verify is on', async () => {
    const a = as('regasst1');
    await assertSucceeds(setDoc(doc(a, 'intakes/JAN28'), newIntake()));
    await assertSucceeds(updateDoc(doc(a, 'intakes/JAN28'), { admissionOpen: false, ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(a, 'intakes/JAN28'), { sets: { certificate: 17 }, ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(a, 'intakes/JULY26'), { uhpabVerified: true, admissionOpen: false, ...stamp('regasst1') }));
    // The intake rules still hold for an assistant.
    await assertFails(updateDoc(doc(a, 'intakes/JULY26'), { admissionOpen: true, ...stamp('regasst1') }));
    await assertFails(deleteDoc(doc(a, 'intakes/JAN28')));
  });

  it('an assistant admits a student while Auto-verify is on, to an open intake only', async () => {
    await assertSucceeds(admitStudent(doc(as('regasst1'), 'students/a1'), admit()));
    await assertFails(admitStudent(doc(as('regasst1'), 'students/a2'), admit({ personId: 'a2', studentNumber: 'ADM-JULY26-DNE-025', intake: 'JAN27' })));
  });

  it('an assistant re-enters a held student in one batch, and only that closes the old record', async () => {
    await assertSucceeds(reenter('regasst1'));
    const a = as('regasst1');
    await assertFails(updateDoc(doc(a, `students/${person}`), { status: 'active' }));
    await assertFails(updateDoc(doc(a, 'students/n1'), { name: 'Renamed' }));
  });

  it('an assistant sets the student number format but cannot delete it', async () => {
    await assertSucceeds(formats('regasst1'));
    await assertFails(deleteDoc(doc(as('regasst1'), 'settings/studentNumber')));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'settings/studentNumber')));
  });

  it('an assistant may create and edit a student bio', async () => {
    await assertSucceeds(setDoc(doc(as('regasst1'), 'student_bio/PN12345'), bio('regasst1')));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'student_bio/PN12345'), { district: 'Kampala', ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'student_bio/PN12345'), { district: 'Kampala', ...stamp('registrar1') }));
  });

  it('with the Registrar\'s Auto-verify off, none of these writes is allowed to an assistant', async () => {
    await switches({ registrar: false });
    const a = as('regasst1');
    await assertFails(setDoc(doc(a, 'intakes/JAN28'), newIntake()));
    await assertFails(updateDoc(doc(a, 'intakes/JULY26'), { admissionOpen: false, ...stamp('regasst1') }));
    await assertFails(updateDoc(doc(a, 'intakes/JULY26'), { sets: { certificate: 17 }, ...stamp('regasst1') }));
    await assertFails(admitStudent(doc(a, 'students/a1'), admit()));
    await assertFails(reenter('regasst1'));
    await assertFails(formats('regasst1'));
    await assertFails(setDoc(doc(a, 'student_bio/PN12345'), bio('regasst1')));
    await assertFails(setDoc(doc(a, `student_movements/${person}/events/m1`), movement('regasst1')));
    // The Registrar still can.
    await assertSucceeds(admitStudent(doc(as('registrar1'), 'students/a1'), admit()));
    await assertSucceeds(reenter('registrar1'));
  });

  it('nobody else gains these powers', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'bursarasst1', 'askari1']) {
      await assertFails(setDoc(doc(as(uid), 'intakes/JAN28'), newIntake()));
      await assertFails(formats(uid));
      await assertFails(reenter(uid));
    }
  });
});
