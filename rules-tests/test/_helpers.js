'use strict';

const fs = require('fs');
const path = require('path');
const { initializeTestEnvironment } = require('@firebase/rules-unit-testing');
const {
  doc,
  setDoc,
  serverTimestamp,
  writeBatch,
  deleteField,
} = require('firebase/firestore');

let realEnv;

// Set by the `before` hook below; test files hold this object from the start.
const env = {
  // Real sign-in tokens always carry `auth_time`; tests get a fresh one unless
  // they pass their own.
  authenticatedContext: (uid, claims = {}) =>
    realEnv.authenticatedContext(uid, {
      auth_time: Math.floor(Date.now() / 1000),
      ...claims,
    }),
  unauthenticatedContext: (...a) => realEnv.unauthenticatedContext(...a),
  withSecurityRulesDisabled: (...a) => realEnv.withSecurityRulesDisabled(...a),
  clearFirestore: () => realEnv.clearFirestore(),
  cleanup: () => realEnv.cleanup(),
};

const subject = {
  name: 'Anatomy',
  programType: 'nursing',
  year: 1,
  semester: 1,
};

before(async () => {
  realEnv = await initializeTestEnvironment({
    projectId: 'demo-school',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', '..', 'firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const staff = (name, role, status = 'active') => ({
      name,
      email: `${name.toLowerCase()}@example.com`,
      role,
      status,
    });
    await setDoc(doc(db, 'system/setup'), { principalUid: 'principal1', createdAt: new Date() });
    // The Worker records these at sign-up; new people must be staff accounts.
    for (const uid of ['applicant1', 'newtutor', 'newtutor2', 'newtutor3']) {
      await setDoc(doc(db, `account_kinds/${uid}`), { kind: 'staff' });
    }
    await setDoc(doc(db, 'staff/principal1'), staff('Principal', 'principal'));
    await setDoc(doc(db, 'staff/registrar1'), staff('Registrar', 'registrar'));
    await setDoc(doc(db, 'staff/registrar2'), staff('Suspended', 'registrar', 'suspended'));
    await setDoc(doc(db, 'staff/bursar1'), staff('Bursar', 'bursar'));
    await setDoc(doc(db, 'staff/deputy1'), staff('Deputy', 'deputyPrincipal'));
    await setDoc(doc(db, 'staff/deputy2'), staff('Terminated', 'deputyPrincipal', 'suspended'));
    await setDoc(doc(db, 'staff/director1'), { ...staff('Director1', 'director'), leading: true });
    await setDoc(doc(db, 'staff/director2'), { ...staff('Director2', 'director'), leading: false });
    await setDoc(doc(db, 'staff/director3'), { ...staff('Director3', 'director', 'suspended'), leading: false });
    await setDoc(doc(db, 'staff/askari1'), { ...staff('Askari', 'staffMember'), position: 'Askari' });
    await setDoc(doc(db, 'staff/regasst1'), { ...staff('RegAsst', 'staffMember'), position: 'Deputy Registrar', roles: ['registrarAssistant'] });
    await setDoc(doc(db, 'staff/bursarasst1'), { ...staff('BursarAsst', 'staffMember'), position: 'Assistant Bursar', roles: ['bursarAssistant'] });
    await setDoc(doc(db, 'staff/publisher1'), { ...staff('Publisher', 'staffMember'), position: 'Chaplain', roles: ['publisher'] });
    await setDoc(doc(db, 'staff/regasst2'), { ...staff('RegAsstOff', 'staffMember', 'suspended'), position: 'Deputy Registrar', roles: ['registrarAssistant'] });
    // A tutor is a staff member holding the tutor role.
    const tutorStaff = (name, status) => ({ ...staff(name, 'staffMember', status), position: 'Tutor', roles: ['tutor'] });
    await setDoc(doc(db, 'staff/tutor1'), { ...tutorStaff('T', 'active'), email: 't@example.com' });
    await setDoc(doc(db, 'staff/tutor2'), { ...tutorStaff('S', 'suspended'), email: 's@example.com' });
    await setDoc(doc(db, 'staff/tutor3'), { ...tutorStaff('U', 'active'), email: 'u@example.com' });
    await setDoc(doc(db, 'tutor_assignments/tutor1_s1'), { tutorId: 'tutor1', subjectId: 's1' });
    await setDoc(doc(db, 'tutor_assignments/tutor2_s1'), { tutorId: 'tutor2', subjectId: 's1' });
    await setDoc(doc(db, 'public_posts/pub1'), { ...basePost('tutor1', 'T', 'tutor'), status: 'published', createdAt: new Date() });
    await setDoc(doc(db, 'public_posts/pend1'), { ...basePost('tutor1', 'T', 'tutor'), status: 'pending', createdAt: new Date() });
    await setDoc(doc(db, 'timetables/tt_draft'), { ...ttBase('registrar1'), status: 'draft', createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, 'timetables/tt_pub'), { ...ttBase('registrar1'), status: 'published', createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, 'subjects/s1'), subject);
    await setDoc(doc(db, 'content_items/existing1'), {
      subjectId: 's1', category: 'Notes', fileName: 'a.pdf',
      fileUrl: 'https://example.com/a.pdf', storagePath: 'x/a.pdf',
      isArchived: false, uploadedByTutorId: 'tutor1',
    });
    await setDoc(doc(db, 'students/stu1'), { admissionNumber: 'X', name: 'Student', status: 'active' });
    await setDoc(doc(db, 'intakes/JULY26'), { label: 'JULY26', admissionOpen: true, uhpabVerified: false, sets: {}, createdBy: 'registrar1', createdAt: new Date() });
    await setDoc(doc(db, 'intakes/JAN26'), { label: 'JAN26', admissionOpen: false, uhpabVerified: false, sets: {}, createdBy: 'registrar1', createdAt: new Date() });
    await setDoc(doc(db, 'intakes/JULY25'), { label: 'JULY25', admissionOpen: false, uhpabVerified: true, sets: {}, createdBy: 'registrar1', createdAt: new Date() });
    await setDoc(doc(db, 'admins/legacy'), { name: 'Old', email: 'old@example.com' });
  });
});

const newStaff = (createdBy, role) => ({
  name: 'New Person',
  email: 'new.person@example.com',
  role,
  status: 'active',
  createdAt: serverTimestamp(),
  createdBy,
});

// The rank a suspension must record for this caller.
const rankOf = (uid) =>
  uid.startsWith('director') ? 3 : /^(principal|deputy)/.test(uid) ? 2 : 1;

const statusChange = (updatedBy, status) => ({
  status,
  ...(status === 'suspended' ? { suspendedRank: rankOf(updatedBy) } : {}),
  updatedAt: serverTimestamp(),
  updatedBy,
});

const terminateStamp = (uid, reason = 'dismissed', extra = {}) => ({
  terminatedAt: serverTimestamp(),
  terminatedBy: uid,
  terminationReason: reason,
  ...extra,
});

const staffTerminate = (uid, reason, extra) => ({
  ...statusChange(uid, 'terminated'),
  ...terminateStamp(uid, reason, extra),
});

const tutorTerminate = (uid, reason, extra) => ({
  status: 'terminated',
  ...terminateStamp(uid, reason, extra),
});

const tutorSelfEnd = (uid) => tutorTerminate(uid, 'resigned');

const reinstate = (uid, extra = {}) => ({
  status: 'active',
  reinstatedAt: serverTimestamp(),
  reinstatedBy: uid,
  terminatedAt: deleteField(),
  terminatedBy: deleteField(),
  terminationReason: deleteField(),
  ...extra,
});

const basePost = (authorId, authorName, authorRole) => ({
  title: 'Open day',
  body: 'Everyone is welcome.',
  category: 'announcement',
  authorId,
  authorName,
  authorRole,
});

const newPost = (authorId, authorName, authorRole, status, extra = {}) => ({
  ...basePost(authorId, authorName, authorRole),
  status,
  createdAt: serverTimestamp(),
  ...extra,
});

// A student record belongs to a person; a new person's ID is the record's ID.
const withPerson = (id, data) => ({ personId: id, ...data });

// An admission number's document in admission_numbers; same key as the app's
// AdmissionNumber.bioKey.
const numberKey = (n) => (n.includes('/') ? n.replaceAll('/', '_') : `N_${n}`);

// An admission is one batch: the student record and the reservation of its
// number (the rules refuse a record without it). Takes the record's reference.
const admitStudent = (ref, data) => {
  const db = ref.firestore;
  const batch = writeBatch(db);
  batch.set(ref, data);
  if (typeof data.admissionNumber === 'string') {
    batch.set(doc(db, `admission_numbers/${numberKey(data.admissionNumber)}`),
      { admissionNumber: data.admissionNumber, studentId: ref.id });
  }
  return batch.commit();
};

const ttBase = (uid) => ({
  title: 'Class Timetable',
  type: 'class',
  audience: 'students',
  status: 'draft',
  rows: 2,
  cols: 2,
  colWidths: [120, 120],
  cells: { r0c0: { t: 'Time', B: true } },
  footnotes: [],
  createdBy: uid,
  updatedBy: uid,
});

const newTimetable = (uid, extra = {}) => ({
  ...ttBase(uid),
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...extra,
});

const ttEdit = (uid, extra = {}) => ({
  title: 'Edited title',
  updatedAt: serverTimestamp(),
  updatedBy: uid,
  ...extra,
});

const as = (uid) => env.authenticatedContext(uid).firestore();

const anon = () => env.unauthenticatedContext().firestore();

// A signed-in student account. `pinUntil` is the PIN session the Worker sets
// after a correct PIN (seconds since 1970): live by default; null leaves the
// claim off, as it is before the PIN is entered or after sign-out.
const student = (uid, pinUntil = Math.floor(Date.now() / 1000) + 3600) =>
  env.authenticatedContext(uid, pinUntil === null ? {} : { pinUntil }).firestore();

// A guardian session: the Worker's `guardianOf` (student key) and
// `guardianOfId` (students record id) claims. Read-only by the rules.
const guardian = (uid, key, id) =>
  env.authenticatedContext(uid, { guardianOf: key, guardianOfId: id }).firestore();

// ---------------------------------------------------------------------------
// Terminate, archive and reinstate (staff and tutors), and a leaver's work
// ---------------------------------------------------------------------------

const seedTerminated = async () => {
  const ended = {
    status: 'terminated',
    terminatedAt: new Date(),
    terminatedBy: 'principal1',
    terminationReason: 'leftAndAbsent',
  };
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const staff = (name, role) => ({ name, email: `${name.toLowerCase()}@example.com`, role, ...ended });
    await setDoc(doc(db, 'staff/gone_bursar'), staff('GoneBursar', 'bursar'));
    await setDoc(doc(db, 'staff/gone_registrar'), staff('GoneRegistrar', 'registrar'));
    await setDoc(doc(db, 'staff/gone_deputy'), staff('GoneDeputy', 'deputyPrincipal'));
    await setDoc(doc(db, 'staff/gone_tutor'), { ...staff('Gone', 'staffMember'), email: 'gone@example.com', position: 'Tutor', roles: ['tutor'] });
    // A leftover assignment of a tutor who has already left.
    await setDoc(doc(db, 'tutor_assignments/gone_tutor_s1'), { tutorId: 'gone_tutor', subjectId: 's1' });
  });
};

const staffReinstate = (uid) => reinstate(uid, { updatedAt: serverTimestamp(), updatedBy: uid });

module.exports = {
  env,
  subject,
  newStaff,
  statusChange,
  terminateStamp,
  staffTerminate,
  tutorTerminate,
  tutorSelfEnd,
  reinstate,
  basePost,
  newPost,
  withPerson,
  numberKey,
  admitStudent,
  ttBase,
  newTimetable,
  ttEdit,
  as,
  anon,
  student,
  guardian,
  seedTerminated,
  staffReinstate,
};
