// Run with: node --test tool/seed_mock_school.test.js
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { buildMockSchool, checkSchool, TRACKS } = require('./seed_mock_school');

const school = buildMockSchool({ password: 'MockSchool#2027', codes: true });

test('the school is whole: 10+ students per class, a tutor for every subject and topic', () => {
  assert.deepStrictEqual(checkSchool(school), []);
});

test('all 28 classes of the six tracks exist', () => {
  assert.strictEqual(school.classes.length, 28);
  assert.strictEqual(Object.keys(TRACKS).length, 6);
});

test('student numbers are valid and their reservations point back', () => {
  const byPath = new Map(school.docs.map((d) => [d.path, d.data]));
  for (const st of school.students) {
    assert.match(st.number, /^ADM-(JAN26|JULY26)-(CN|CM|DND|DMD|DNE|DME)-\d{3,}$/);
    assert.match(st.number, /^[A-Z0-9][A-Z0-9/.\-]{2,29}$/);
    const rec = byPath.get(`students/${st.id}`);
    assert.strictEqual(rec.studentNumber, st.number);
    const reserved = byPath.get(`student_numbers/${st.number.replaceAll('/', '_')}`);
    assert.deepStrictEqual(reserved, { studentNumber: st.number, studentId: st.id });
  }
});

test('fee ids follow {paymentNumber}_Y{year}S{semester} and paid matches the payments', () => {
  const fees = school.docs.filter((d) => /^student_fees\/[^/]+$/.test(d.path));
  assert.strictEqual(fees.length, school.students.length);
  for (const f of fees) {
    const d = f.data;
    assert.strictEqual(f.path, `student_fees/${d.paymentNumber}_Y${d.year}S${d.semester}`);
    const paid = school.docs
      .filter((x) => x.path.startsWith(`${f.path}/payments/`))
      .reduce((n, x) => n + x.data.amount, 0);
    assert.strictEqual(d.paid, paid);
  }
});

test('every account has a unique email and uid, and a staff, tutor, applicant or student record', () => {
  const emails = new Set(school.users.map((u) => u.email));
  const uids = new Set(school.users.map((u) => u.uid));
  assert.strictEqual(emails.size, school.users.length);
  assert.strictEqual(uids.size, school.users.length);
  const paths = new Set(school.docs.map((d) => d.path));
  for (const u of school.users) {
    const has = paths.has(`staff/${u.uid}`) || paths.has(`tutors/${u.uid}`)
      || paths.has(`staff_applications/${u.uid}`) || paths.has(`student_links/${u.uid}`);
    assert.ok(has, `${u.uid} has no record`);
  }
});

test('the first student of every class has an activated sign-in the Worker can resolve', () => {
  const byPath = new Map(school.docs.map((d) => [d.path, d.data]));
  const firsts = school.students.filter((st) => st.first);
  assert.strictEqual(firsts.length, 28);
  for (const st of firsts) {
    const key = st.number.replaceAll('/', '_');
    const owner = byPath.get(`student_link_owners/${key}`);
    const link = byPath.get(`student_links/${owner.uid}`);
    assert.strictEqual(link.studentId, st.id);
    assert.strictEqual(link.studentKey, key);
    const user = school.users.find((u) => u.uid === owner.uid);
    assert.strictEqual(user.email, link.loginEmail);
    assert.match(link.loginEmail, /^[a-z0-9_-]+@students\.school\.invalid$/);
    assert.deepStrictEqual(byPath.get(`account_kinds/${owner.uid}`), { kind: 'student' });
  }
});

test('assignment ids are {tutorId}_{subjectId}', () => {
  for (const a of school.assignments) {
    assert.ok(school.docs.some((d) => d.path === `tutor_assignments/${a.tutor.uid}_${a.subject}`));
  }
});

test('there is exactly one Leading Director, a Principal, a Deputy, a Registrar and a Bursar', () => {
  const staff = school.docs.filter((d) => /^staff\/[^/]+$/.test(d.path)).map((d) => d.data);
  assert.strictEqual(staff.filter((s) => s.leading).length, 1);
  for (const role of ['principal', 'deputyPrincipal', 'registrar', 'bursar']) {
    assert.strictEqual(staff.filter((s) => s.role === role).length, 1, role);
  }
  assert.strictEqual(staff.filter((s) => s.role === 'director').length, 3);
});
