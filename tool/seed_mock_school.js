#!/usr/bin/env node
// Fills a Firebase project with a complete MOCK school, so the school can be
// tested end to end before real data goes in. The reset workflow
// (.github/workflows/reset-firebase-data.yml) wipes Firestore and Auth; this
// is its counterpart (.github/workflows/seed-mock-school.yml).
//
//   node tool/seed_mock_school.js <project-id>            push to Firebase
//   node tool/seed_mock_school.js --dry-run               build only, print counts
//   node tool/seed_mock_school.js <project-id> --yes      skip the 5 second pause
//   node tool/seed_mock_school.js --dry-run --per-class=43   about 1,200 students (28 x 43)
//
// Environment:
//   GOOGLE_APPLICATION_CREDENTIALS  service account JSON (push only)
//   MOCK_PASSWORD                   password of the mock staff and tutor accounts
//                                   (default @Staff2026)
//   MOCK_STUDENT_PASSWORD           password of the mock student accounts
//                                   (default @Student2026)
//   ACCESS_CODE_KEY                 optional: the Worker's secret. When set, each
//                                   staff member and tutor also gets a confirmed
//                                   access code, so they can sign in on a new
//                                   device at once. Without it, issue codes
//                                   in the app as usual.
//
// What it makes (all of it recognisable: staff and tutor emails are named for the position, like principal@mock.principal.test; the rest end in @mock.school.test):
//   - the school's identity, setup marker, semester dates, intakes
//   - Leading Director + 2 Directors, Principal, Deputy, Registrar, Bursar,
//     a Librarian, a Registrar assistant and a Bursar assistant
//   - 30 tutors, 3 more waiting for approval
//   - every class of all six tracks (28 classes), 12 students in each (or
//     --per-class=N, for a bigger school), every
//     class with 6 subjects of 4 topics; every subject and every topic has a
//     tutor
//   - class tuition, a payment number, a fee record and payments per student
//   - student 001 of every class (28) with a sign-in already activated: sign
//     in with the admission number (e.g. ADM-JULY26-CN-001) and the student password.
//     The other 11 of each class are left for the Registrar to activate.
//   - a Nurse (Hellen Namuli), a Clinical Instructor and a Sports Master, and
//     the Nurse's drug stock: 12 drugs (one out, one low, one expiring soon,
//     one expired) with their history and the alerts the office received
//   - public posts, pending staff applications, public admission applications
//
// Not made: files (content uploads, photos, PDFs live in Storage and the
// Worker's bucket), results, attendance, timetables.
//
// Safe to run twice: accounts and documents have fixed ids and are replaced.
'use strict';
const crypto = require('crypto');

// ---------------------------------------------------------------- helpers

// A small seeded generator, so every run builds the same school.
function rng(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const slug = (s) => s.toLowerCase().replace(/&/g, 'and').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const pad = (n, w) => String(n).padStart(w, '0');
const day = (d) => d.toISOString().slice(0, 10);
const addDays = (d, n) => new Date(d.getTime() + n * 86400000);

const FIRST = ['Mary', 'Grace', 'Esther', 'Sarah', 'Ruth', 'Joy', 'Agnes', 'Betty', 'Doreen', 'Florence',
  'Gladys', 'Harriet', 'Irene', 'Juliet', 'Kevin', 'Leonard', 'Moses', 'Nathan', 'Oscar', 'Peter',
  'Quinto', 'Robert', 'Samuel', 'Timothy', 'Umar', 'Vincent', 'Winnie', 'Yusuf', 'Zainab', 'Brenda',
  'Catherine', 'David', 'Emmanuel', 'Faith', 'George', 'Hellen', 'Isaac', 'Jackline', 'Kenneth', 'Lydia'];
const LAST = ['Akello', 'Byaruhanga', 'Chebet', 'Driciru', 'Ekirapa', 'Fiona', 'Gumisiriza', 'Habimana',
  'Ibanda', 'Jjuuko', 'Kabagambe', 'Lubega', 'Mugisha', 'Nakato', 'Okello', 'Namubiru', 'Opio',
  'Ssemakula', 'Tumusiime', 'Atuhaire', 'Birungi', 'Kyomuhendo', 'Musoke', 'Nabirye', 'Ojok',
  'Tendo', 'Wanyama', 'Zawedde', 'Amongin', 'Kasozi'];

const MIDDLE = ['Amooti', 'Barbra', 'Clare', 'Denis', 'Edith', 'Fred', 'Gloria', 'Henry', 'Immaculate',
  'John', 'Kevina', 'Lawrence', 'Mercy', 'Noah', 'Olivia', 'Patrick', 'Rebecca', 'Simon', 'Teddy', 'Wilson'];

// -------------------------------------------------------------- the school

const TRACKS = {
  certificateMidwifery: { label: 'Certificate – Midwifery', code: 'CM', years: { 1: 2, 2: 2, 3: 1 }, field: 'midwifery', series: 'certificate' },
  certificateNursing: { label: 'Certificate – Nursing', code: 'CN', years: { 1: 2, 2: 2, 3: 1 }, field: 'nursing', series: 'certificate' },
  diplomaDirectMidwifery: { label: 'Diploma Direct Entry – Midwifery', code: 'DMD', years: { 1: 2, 2: 2, 3: 2 }, field: 'midwifery', series: 'diplomaDirect' },
  diplomaDirectNursing: { label: 'Diploma Direct Entry – Nursing', code: 'DND', years: { 1: 2, 2: 2, 3: 2 }, field: 'nursing', series: 'diplomaDirect' },
  diplomaExtensionMidwifery: { label: 'Diploma Extension – Midwifery', code: 'DME', years: { 1: 2, 2: 1 }, field: 'midwifery', series: 'diplomaExtension' },
  diplomaExtensionNursing: { label: 'Diploma Extension – Nursing', code: 'DNE', years: { 1: 2, 2: 1 }, field: 'nursing', series: 'diplomaExtension' },
};

// Six subjects per class, four topics each. The first three subjects are
// shared by both fields; the last three depend on the field.
const COMMON = [
  ['Anatomy and Physiology', ['Cells and tissues', 'Skeletal and muscular systems', 'Circulatory system', 'Respiratory system']],
  ['Microbiology and Infection Prevention', ['Types of microorganisms', 'Sterilisation and disinfection', 'Standard precautions', 'Outbreak control']],
  ['Communication and Ethics', ['Therapeutic communication', 'Patient rights', 'Professional ethics', 'Counselling basics']],
];
const FIELD = {
  nursing: [
    ['Fundamentals of Nursing', ['Nursing process', 'Vital signs', 'Hygiene and comfort', 'Wound care']],
    ['Medical-Surgical Nursing', ['Cardiac conditions', 'Respiratory conditions', 'Diabetes care', 'Pre and post-operative care']],
    ['Community Health Nursing', ['Primary health care', 'Immunisation', 'Health education', 'Home visiting']],
  ],
  midwifery: [
    ['Fundamentals of Midwifery', ['Antenatal care', 'Normal labour', 'Postnatal care', 'Newborn care']],
    ['Obstetrics and Gynaecology', ['Obstetric emergencies', 'Family planning', 'Gynaecological conditions', 'Safe motherhood']],
    ['Reproductive and Child Health', ['Maternal nutrition', 'Child growth', 'HIV and PMTCT', 'Adolescent health']],
  ],
};
const ROMAN = { '1': 'I', '2': 'II', '3': 'III' };

const TUITION = { certificate: 1450000, diplomaDirect: 1850000, diplomaExtension: 1650000 };
const STUDENTS_PER_CLASS = 12;
const TUTOR_COUNT = 30;

// ------------------------------------------------------------- the builder

function buildMockSchool({ password = '@Staff2026', studentPassword = '@Student2026', now = new Date('2026-12-22T08:00:00Z'), codes = false, perClass = STUDENTS_PER_CLASS } = {}) {
  const rand = rng(256);
  const pick = (list) => list[Math.floor(rand() * list.length)];
  const users = [];   // Firebase Auth accounts
  const docs = [];    // { path, data }
  const logins = [];  // for the person running the seed
  const emails = new Set();
  const put = (path, data) => docs.push({ path, data });
  const nameCount = new Map();
  const noCode = new Set(); // applicants and tutors still waiting: no code yet

  const person = (first, last, tag) => {
    let email = `${slug(first)}.${slug(last)}@mock.school.test`;
    let n = 1;
    while (emails.has(email)) email = `${slug(first)}.${slug(last)}${++n}@mock.school.test`;
    emails.add(email);
    const phone = `+2567${pad(Math.floor(rand() * 100000000), 8)}`;
    return { name: `${first} ${last}`, email, phone, tag };
  };
  // A position's account is named for the position: the Principal is
  // principal@mock.principal.test, the second Director director2@mock.director.test.
  // People who are not a position (students) keep name-based addresses.
  const asPosition = (p, label, n = '') => {
    emails.delete(p.email);
    const s = slug(label);
    p.email = `${s}${n}@mock.${s}.test`;
    emails.add(p.email);
    return p;
  };
  const uniquePerson = (tag) => {
    for (let tries = 0; ; tries++) {
      // 40 first names and 30 last names make 1,200 combinations. A bigger
      // school (--per-class) runs past that, so a middle name is added then.
      const first = pick(FIRST);
      const last = tries < 40 ? pick(LAST) : `${pick(MIDDLE)} ${pick(LAST)}`;
      const key = `${first} ${last}`;
      if (!nameCount.has(key)) { nameCount.set(key, 1); return person(first, last, tag); }
    }
  };
  const account = (uid, p, role) => {
    users.push({ uid, email: p.email, password, displayName: p.name, phoneNumber: undefined });
    logins.push({ role, name: p.name, email: p.email });
  };

  // --- identity, setup, calendar ---
  const founded = 2009;
  const leadUid = 'mock_director_lead';
  put('system/setup', { directorUid: leadUid, createdAt: addDays(now, -400) });
  put('system/registration', { open: true, changedBy: leadUid, changedAt: addDays(now, -400) });
  put('school/bio', {
    name: 'Mock School of Nursing and Midwifery',
    motto: 'Care with knowledge',
    address: 'Plot 12, Hospital Road, Mbarara',
    phone: '+256700000000',
    email: 'info@mock.school.test',
    yearFounded: founded,
    codes: {
      moes: { label: 'MoES', value: 'MOCK-MOES-001', verified: true },
      unmc: { label: 'UNMC', value: 'MOCK-UNMC-001', verified: true },
      uhpab: { label: 'UHPAB', value: '', verified: false },
    },
    updatedAt: addDays(now, -399),
    updatedBy: leadUid,
  });
  put('settings/semester', {
    startsOn: day(addDays(now, -60)),
    endsOn: day(addDays(now, 80)),
    nextStartsOn: day(addDays(now, 110)),
    nextEndsOn: day(addDays(now, 250)),
    updatedBy: leadUid,
    updatedAt: addDays(now, -61),
  });
  put('intakes/JAN26', { label: 'JAN26', admissionOpen: false, uhpabVerified: true, sets: { certificate: 21, diplomaDirect: 14, diplomaExtension: 9 }, createdBy: 'mock_registrar', createdAt: addDays(now, -360) });
  put('intakes/JULY26', { label: 'JULY26', admissionOpen: false, uhpabVerified: true, sets: { certificate: 22, diplomaDirect: 15, diplomaExtension: 10 }, createdBy: 'mock_registrar', createdAt: addDays(now, -180) });
  put('intakes/JAN27', { label: 'JAN27', admissionOpen: true, uhpabVerified: false, sets: {}, createdBy: 'mock_registrar', createdAt: addDays(now, -30) });

  // --- leadership and senior staff ---
  const staff = [];
  const addStaff = (uid, p, role, extra = {}) => {
    account(uid, p, extra.position || role);
    put(`staff/${uid}`, {
      name: p.name, email: p.email, phone: p.phone, role, status: 'active',
      createdAt: addDays(now, -390), createdBy: uid === leadUid ? uid : leadUid, ...extra.fields,
    });
    put(`account_kinds/${uid}`, { kind: 'staff', setAt: addDays(now, -390) });
    staff.push({ uid, role, name: p.name });
  };
  const directors = [leadUid, 'mock_director_2', 'mock_director_3'];
  addStaff(leadUid, asPosition(person('Joseph', 'Mutabazi'), 'Leading Director'), 'director', { position: 'Leading Director', fields: { leading: true } });
  addStaff('mock_director_2', asPosition(person('Rebecca', 'Nankya'), 'Director', 1), 'director', { position: 'Director' });
  addStaff('mock_director_3', asPosition(person('Patrick', 'Kiiza'), 'Director', 2), 'director', { position: 'Director' });
  put('director_roster/current', { uids: directors });
  for (const uid of directors) {
    put(`director_profiles/${uid}`, { phone: '+256700000001', address: 'Mbarara', updatedAt: addDays(now, -300) });
  }
  addStaff('mock_principal', asPosition(person('Dorothy', 'Tumwesigye'), 'Principal'), 'principal');
  addStaff('mock_deputy', asPosition(person('Samuel', 'Bagonza'), 'Deputy Principal'), 'deputyPrincipal');
  addStaff('mock_registrar', asPosition(person('Annet', 'Nabukenya'), 'Registrar'), 'registrar');
  addStaff('mock_bursar', asPosition(person('Moses', 'Rwakaikara'), 'Bursar'), 'bursar');
  addStaff('mock_librarian', asPosition(person('Lilian', 'Kobusingye'), 'Librarian'), 'staffMember', { position: 'Librarian', fields: { position: 'Librarian', roles: [] } });
  addStaff('mock_secretary', asPosition(person('Brian', 'Ssebunya'), 'Registrar Assistant'), 'staffMember', { position: 'Deputy Registrar', fields: { position: 'Deputy Registrar', roles: ['registrarAssistant'] } });
  addStaff('mock_accounts_clerk', asPosition(person('Prossy', 'Namatovu'), 'Bursar Assistant'), 'staffMember', { position: 'Bursar assistant', fields: { position: 'Accounts clerk', roles: ['bursarAssistant'] } });

  // --- tutors ---
  const tutors = [];
  for (let i = 1; i <= TUTOR_COUNT + 3; i++) {
    const pending = i > TUTOR_COUNT;
    const p = pending
      ? asPosition(uniquePerson('tutor'), 'Pending Tutor', i - TUTOR_COUNT)
      : asPosition(uniquePerson('tutor'), 'Tutor', i);
    const uid = `mock_tutor_${pad(i, 2)}`;
    account(uid, p, pending ? 'Tutor (waiting for approval)' : 'Tutor');
    if (pending) {
      // A tutor applies as staff, with the position Tutor.
      noCode.add(uid);
      put(`staff_applications/${uid}`, {
        name: p.name, email: p.email, phone: p.phone, position: 'Tutor',
        description: '', isOther: false, status: 'pending', verified: true,
        createdAt: addDays(now, -3),
      });
    } else {
      // An active tutor is a staff member holding the tutor role.
      put(`staff/${uid}`, {
        name: p.name, email: p.email, phone: p.phone, role: 'staffMember',
        position: 'Tutor', roles: ['tutor'], status: 'active',
        createdAt: addDays(now, -300 + i), createdBy: leadUid,
      });
    }
    put(`account_kinds/${uid}`, { kind: 'staff', setAt: addDays(now, -300) });
    if (!pending) tutors.push({ uid, name: p.name });
  }

  // --- classes, subjects, topics, tutors ---
  const classes = [];
  const subjects = [];
  const assignments = [];
  let subjectIndex = 0;
  for (const [programType, track] of Object.entries(TRACKS)) {
    for (const [yearKey, semCount] of Object.entries(track.years)) {
      for (let semester = 1; semester <= semCount; semester++) {
        const year = Number(yearKey);
        classes.push({ programType, year, semester, track });
        const list = [...COMMON, ...FIELD[track.field]];
        for (const [name, topics] of list) {
          const unit = (year - 1) * 2 + semester;
          const subjectName = `${name} ${ROMAN[Math.min(unit, 3)] || unit}`;
          const id = `${programType}_Y${year}S${semester}_${slug(name)}`;
          subjects.push({ id, name: subjectName, programType, year, semester, topics });
          put(`subjects/${id}`, { name: subjectName, programType, year, semester, createdAt: addDays(now, -380), topics });
          // Every subject has a main tutor; every third one is shared, with
          // the topics split between two tutors.
          const main = tutors[subjectIndex % tutors.length];
          if (subjectIndex % 3 === 2) {
            const other = tutors[(subjectIndex + 7) % tutors.length];
            const half = topics.length / 2;
            assignments.push({ tutor: main, subject: id, topics: topics.slice(0, half) });
            assignments.push({ tutor: other, subject: id, topics: topics.slice(half) });
          } else {
            assignments.push({ tutor: main, subject: id, topics: [] });
          }
          subjectIndex++;
        }
      }
    }
  }
  for (const a of assignments) {
    put(`tutor_assignments/${a.tutor.uid}_${a.subject}`, {
      tutorId: a.tutor.uid, subjectId: a.subject, assignedAt: addDays(now, -290), topics: a.topics,
    });
  }

  // --- tuition ---
  for (const c of classes) {
    put(`class_tuition/${c.programType}_Y${c.year}S${c.semester}`, {
      programType: c.programType, year: c.year, semester: c.semester,
      tuition: TUITION[c.track.series], updatedBy: 'mock_bursar', updatedAt: addDays(now, -70),
    });
  }

  // --- students, their numbers, payment numbers, fees and payments ---
  const students = [];
  const seqCount = new Map();
  const intakeFor = (c) => (c.year === 1 && c.semester === 1 ? 'JULY26' : 'JAN26');
  const methods = ['bank', 'schoolPay'];
  for (const c of classes) {
    for (let n = 1; n <= perClass; n++) {
      const p = uniquePerson('student');
      // ADM-<intake>-<track>-<running number>, as the app suggests. The running
      // number counts on through all the classes of an intake and track.
      const intake = intakeFor(c);
      const seqKey = `${intake}-${c.track.code}`;
      const seq = (seqCount.get(seqKey) || 0) + 1;
      seqCount.set(seqKey, seq);
      const number = `ADM-${seqKey}-${pad(seq, 3)}`;
      const key = number.replaceAll('/', '_');
      const id = `mock_${slug(number)}`;
      const admittedAt = addDays(now, -90 - c.year * 30);
      put(`students/${id}`, {
        admissionNumber: number, name: p.name, programType: c.programType, year: c.year,
        semester: c.semester, status: 'active', admittedAt, intake,
        setNumber: { certificate: 21, diplomaDirect: 14, diplomaExtension: 9 }[c.track.series] + (intake === 'JULY26' ? 1 : 0),
      });
      put(`admission_numbers/${key}`, { admissionNumber: number, studentId: id });
      students.push({ id, number, name: p.name, c, first: n === 1 });

      // Student 001 of every class already has a sign-in (as if activated), so
      // the student app can be tried at once. The others are left to be
      // activated by the Registrar. Sign in with the admission number and the
      // student password; the app asks the Worker for the account's email, which
      // is this hidden address.
      if (n === 1) {
        const uid = `mock_student_${slug(number)}`;
        const loginEmail = `${key.toLowerCase()}@students.school.invalid`;
        users.push({ uid, email: loginEmail, password: studentPassword, displayName: p.name });
        logins.push({ role: 'Student', name: p.name, email: number });
        put(`student_link_owners/${key}`, { uid, linkedAt: addDays(now, -60) });
        put(`student_links/${uid}`, {
          studentId: id, admissionNumber: number, admissionKey: key, loginEmail, linkedAt: addDays(now, -60),
        });
        put(`account_kinds/${uid}`, { kind: 'student' });
        noCode.add(uid);
      }

      const paymentNumber = crypto.createHash('sha256').update(number).digest('hex').slice(0, 7).toUpperCase();
      put(`fee_numbers/${paymentNumber}`, { admissionNumber: number, updatedBy: 'mock_bursar', updatedAt: addDays(now, -65) });
      const tuition = TUITION[c.track.series];
      // A spread of fee states: a quarter paid in full, half part paid, a
      // quarter nothing yet.
      const state = n % 4;
      const total = state === 0 ? tuition : state === 1 || state === 2 ? Math.round((tuition * (0.3 + 0.2 * state)) / 10000) * 10000 : 0;
      const feeId = `${paymentNumber}_Y${c.year}S${c.semester}`;
      put(`student_fees/${feeId}`, {
        paymentNumber, admissionNumber: number, name: p.name, programType: c.programType,
        year: c.year, semester: c.semester, tuition, paid: total,
        ...(total > 0 ? { lastPaymentId: `${feeId}_p1` } : {}),
        updatedBy: 'mock_bursar', updatedAt: addDays(now, -20),
      });
      if (total > 0) {
        put(`student_fees/${feeId}/payments/${feeId}_p1`, {
          amount: total, method: pick(methods), reference: `MOCK${pad(Math.floor(rand() * 1e8), 8)}`,
          createdAt: addDays(now, -20), paidAt: addDays(now, -22),
          recordedBy: { name: 'Moses Rwakaikara', position: 'Bursar' },
        });
      }
    }
  }

  // --- the public space ---
  const posts = [
    ['announcement', 'Welcome to the new semester', 'Classes started this week. Please collect your timetable from the Registrar and check your fee balance with the Bursar.', 'mock_principal'],
    ['event', 'Open day for the January 2027 intake', 'Applicants and their families are invited to tour the wards, skills labs and library. Refreshments will be served.', 'mock_registrar', 30],
    ['announcement', 'January 2027 intake is open', 'Applications for Certificate, Diploma Direct Entry and Diploma Extension programmes are open. Apply online from the public page.', 'mock_registrar'],
    ['sports', 'Inter-school netball: we came second', 'Our team reached the final of the regional netball tournament. Well done to the players and their coach.', 'mock_librarian'],
    ['graduation', 'Graduation day photos and thanks', 'We congratulate the class of 2026 on completing the course. Thank you to the families who joined us.', 'mock_director_2'],
    ['performance', 'Midwives week drama', 'Students staged a drama on safe motherhood. The performance drew a full hall.', 'mock_tutor_04'],
    ['info', 'Library opening hours', 'The library is open from 8 am to 8 pm on weekdays and 9 am to 4 pm on Saturdays.', 'mock_librarian'],
    ['event', 'Clinical skills assessment week', 'Second-year students sit their practical skills assessments next month. The schedule is on the notice board.', 'mock_tutor_11', 21],
    ['announcement', 'Fee payment reminder', 'Please pay your semester fees by bank or School Pay and bring the slip to the Bursar for a receipt.', 'mock_bursar'],
  ];
  const nameOf = (uid) => (staff.find((s) => s.uid === uid) || tutors.find((t) => t.uid === uid)).name;
  const roleOf = (uid) => (staff.find((s) => s.uid === uid) || { role: 'tutor' }).role;
  posts.forEach(([category, title, body, uid, inDays], i) => {
    put(`public_posts/mock_post_${pad(i + 1, 2)}`, {
      title, body, category, authorId: uid, authorName: nameOf(uid), authorRole: roleOf(uid),
      status: 'published', createdAt: addDays(now, -(posts.length - i) * 3),
      ...(category === 'event' ? { eventDate: addDays(now, inDays) } : {}),
    });
  });
  put('public_posts/mock_post_10', {
    title: 'Parents meeting next month', body: 'The Deputy Principal invites parents and sponsors to the semester meeting. Details to follow.',
    category: 'event', authorId: 'mock_deputy', authorName: nameOf('mock_deputy'), authorRole: 'deputyPrincipal',
    status: 'pending', createdAt: addDays(now, -1), eventDate: addDays(now, 40),
  });

  // --- applications from the public ---
  const applicants = [
    ['Technician (laboratory)', 'Laboratory technician for the skills lab', false],
    ['Driver', 'School bus driver, 8 years with a clean licence', false],
    ['Cook', 'Experienced boarding school cook', false],
    ['Security guard', 'Retired army, night shift', true],
  ];
  applicants.forEach(([position, description, isOther], i) => {
    const p = asPosition(uniquePerson('applicant'), 'Staff Applicant', i + 1);
    const uid = `mock_applicant_${pad(i + 1, 2)}`;
    account(uid, p, 'Staff applicant (waiting for approval)');
    noCode.add(uid);
    put(`staff_applications/${uid}`, {
      name: p.name, email: p.email, phone: p.phone, position, description, isOther,
      status: 'pending', verified: true, createdAt: addDays(now, -(i + 1)),
    });
    put(`account_kinds/${uid}`, { kind: 'staff', setAt: addDays(now, -(i + 1)) });
  });

  const programmeSets = [['certificateNursing', 'certificateMidwifery'], ['diplomaDirectNursing'], ['diplomaExtensionMidwifery', 'diplomaExtensionNursing'], ['diplomaDirectMidwifery', 'diplomaDirectNursing'], ['certificateMidwifery']];
  const grades = ['D1', 'D2', 'C3', 'C4', 'C5', 'C6'];
  const tokenHash = crypto.createHash('sha256').update('mock-application').digest('hex');
  // No students means no mock applicants either: the Registrar adds them.
  for (let i = 1; i <= (perClass > 0 ? 8 : 0); i++) {
    const first = pick(FIRST), last = pick(LAST);
    const id = `mockapplication${pad(i, 2)}`;
    const reference = `CONFIGSCH-2026-${pad(900000 + i, 6)}`;
    const submittedAt = addDays(now, -i);
    put(`admission_applications/${id}`, {
      intake: 'JAN27', programmes: programmeSets[i % programmeSets.length],
      fullName: `${first} ${last}`, gender: i % 3 === 0 ? 'male' : 'female',
      dateOfBirth: `${2002 - (i % 4)}-0${(i % 9) + 1}-1${i % 9}`,
      phone: `+2567${pad(Math.floor(rand() * 100000000), 8)}`,
      email: `${slug(first)}.${slug(last)}.applicant${i}@mock.school.test`,
      nationalId: `CM${pad(Math.floor(rand() * 1e10), 10)}`,
      sponsorName: `${pick(FIRST)} ${last}`, sponsorPhone: `+2567${pad(Math.floor(rand() * 100000000), 8)}`,
      previousSchool: ['Mbarara High School', 'Kigezi College', 'Ntare School', 'St. Mary’s Rushoroza'][i % 4],
      indexNumber: `U${pad(1000 + i, 4)}/${pad(100 + i, 3)}`,
      grades: [['Biology'], ['Chemistry'], ['Physics'], ['Mathematics'], ['English']].map(([subject], k) => ({ subject, grade: grades[(i + k) % grades.length] })),
      status: 'submitted', tokenHash, createdAt: addDays(submittedAt, -1),
      paymentStatus: 'unpaid', payment: { method: 'school' }, reference, submittedAt,
    });
    put(`admission_references/${reference}`, { applicationId: id });
    put(`admission_submissions/${id}`, { reference });
  }

  // --- positions without a role, and the Nurse with her drug stock ---
  // Drawn from a generator of their own, so the people above keep their names
  // and emails whenever this part changes.
  const rand2 = rng(2027);
  const extraPerson = (first, last) => {
    let email = `${slug(first)}.${slug(last)}@mock.school.test`;
    let n = 1;
    while (emails.has(email)) email = `${slug(first)}.${slug(last)}${++n}@mock.school.test`;
    emails.add(email);
    return { name: `${first} ${last}`, email, phone: `+2567${pad(Math.floor(rand2() * 100000000), 8)}` };
  };
  addStaff('mock_nurse', asPosition(extraPerson('Hellen', 'Namuli'), 'Nurse'), 'staffMember', { position: 'Nurse', fields: { position: 'Nurse', roles: ['nurse'] } });
  addStaff('mock_clinical_instructor', asPosition(extraPerson('Charles', 'Mwesigwa'), 'Clinical Instructor'), 'staffMember', { position: 'Clinical Instructor', fields: { position: 'Clinical Instructor', roles: [] } });
  addStaff('mock_sports_master', asPosition(extraPerson('Denis', 'Olanya'), 'Sports Master'), 'staffMember', { position: 'Sports Master', fields: { position: 'Sports Master', roles: [] } });

  // [name, unit, quantity now, re-order level, expiry in days (or null), dispensed since opening]
  const drugs = [
    ['Paracetamol 500 mg', 'tablets', 480, 100, 420, 120],
    ['Amoxicillin 250 mg', 'capsules', 90, 60, 300, 110],
    ['Oral rehydration salts', 'sachets', 12, 20, 240, 38],
    ['Artemether-lumefantrine', 'tablets', 0, 24, 180, 72],
    ['Normal saline 500 ml', 'bottles', 40, 15, 200, 20],
    ['Gauze rolls', 'rolls', 25, 10, null, 15],
    ['Disposable gloves', 'boxes', 8, 5, 500, 6],
    ['Syringes 5 ml', 'boxes', 14, 6, 600, 4],
    ['Ibuprofen 400 mg', 'tablets', 200, 50, 25, 60],
    ['Chlorhexidine 5%', 'bottles', 6, 3, -20, 2],
    ['Oxytocin 10 IU', 'ampoules', 30, 20, 90, 10],
    ['Cotrimoxazole 480 mg', 'tablets', 150, 50, 350, 50],
  ];
  const alertTo = [['mock_principal', 'Principal'], ['mock_deputy', 'Deputy'], ['mock_bursar', 'Bursar']];
  drugs.forEach(([name, unit, quantity, reorderLevel, expiresIn, dispensed], i) => {
    const id = `mock_stock_${pad(i + 1, 2)}`;
    put(`drug_stock/${id}`, {
      name, unit, quantity, reorderLevel,
      expiryDate: expiresIn === null ? null : day(addDays(now, expiresIn)),
      updatedBy: 'mock_nurse', updatedByName: 'Hellen Namuli', updatedAt: addDays(now, -10),
    });
    const line = (suffix, change, after, reason, at) => put(`drug_stock_log/${id}_${suffix}`, {
      itemId: id, itemName: name, change, quantityAfter: after, reason,
      byUid: 'mock_nurse', byName: 'Hellen Namuli', at,
    });
    line('a', quantity + dispensed, quantity + dispensed, 'Opening stock', addDays(now, -80));
    line('b', -dispensed, quantity, 'Dispensed to students and staff', addDays(now, -10));
    const out = quantity === 0;
    const low = !out && reorderLevel > 0 && quantity <= reorderLevel;
    if (out || low) {
      for (const [uid, who] of alertTo) {
        put(`notices/mock_stock_alert_${i + 1}_${slug(who)}`, {
          toUid: uid, kind: 'stock_alert', sensitive: true,
          title: out ? 'Drug stock-out' : 'Drug stock low',
          body: out ? `${name} is out of stock.` : `${name} is running low: ${quantity} ${unit} left (re-order level ${reorderLevel}).`,
          fromUid: 'mock_nurse', fromName: 'Hellen Namuli', ref: { type: 'drug_stock', id },
          createdAt: addDays(now, -10), readAt: null,
        });
      }
    }
  });

  // --- optional: confirmed access codes, so mock staff can use a new device ---
  const accessCodes = [];
  if (codes) {
    const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    for (const u of users) {
      if (noCode.has(u.uid)) continue;
      const code = Array.from({ length: 12 }, () => alphabet[Math.floor(rand() * alphabet.length)]).join('');
      accessCodes.push({ uid: u.uid, code });
    }
  }

  return { users, docs, logins, classes, subjects, assignments, students, tutors, accessCodes };
}

// Checks the school is whole: nothing is left without a class, a tutor or a
// topic cover. Returns the list of problems (empty when fine).
function checkSchool(s) {
  const problems = [];
  const perClass = new Map();
  for (const st of s.students) {
    const k = `${st.c.programType}_Y${st.c.year}S${st.c.semester}`;
    perClass.set(k, (perClass.get(k) || 0) + 1);
  }
  for (const c of s.classes) {
    if (s.students.length === 0) break; // a staff-only school has none by design
    const k = `${c.programType}_Y${c.year}S${c.semester}`;
    if ((perClass.get(k) || 0) < 10) problems.push(`${k} has fewer than 10 students`);
  }
  const covered = new Map();
  for (const a of s.assignments) {
    const set = covered.get(a.subject) || new Set();
    if (a.topics.length === 0) set.add('*'); else a.topics.forEach((t) => set.add(t));
    covered.set(a.subject, set);
  }
  for (const sub of s.subjects) {
    const set = covered.get(sub.id);
    if (!set) { problems.push(`${sub.id} has no tutor`); continue; }
    if (!set.has('*')) for (const t of sub.topics) if (!set.has(t)) problems.push(`${sub.id}: topic "${t}" has no tutor`);
  }
  const paths = new Set();
  for (const d of s.docs) {
    if (paths.has(d.path)) problems.push(`duplicate path ${d.path}`);
    paths.add(d.path);
  }
  return problems;
}

// ----------------------------------------------------------------- the push

async function push(projectId, school, accessCodeKey) {
  const { execSync } = require('child_process');
  const root = execSync('npm root -g').toString().trim();
  const load = (name) => require(require.resolve(name, { paths: [root] }));
  const { initializeApp, applicationDefault } = load('firebase-admin/app');
  const { getAuth } = load('firebase-admin/auth');
  const { getFirestore } = load('firebase-admin/firestore');
  initializeApp({ credential: applicationDefault(), projectId });
  const auth = getAuth();
  const db = getFirestore();

  let made = 0, updated = 0;
  for (const u of school.users) {
    try {
      await auth.createUser({ uid: u.uid, email: u.email, password: u.password, displayName: u.displayName, emailVerified: true });
      made++;
    } catch (e) {
      if (e.code !== 'auth/uid-already-exists' && e.code !== 'auth/email-already-exists') throw e;
      await auth.updateUser(u.uid, { email: u.email, password: u.password, displayName: u.displayName, emailVerified: true });
      updated++;
    }
  }
  console.log(`Auth: ${made} accounts made, ${updated} updated`);

  const extra = [];
  if (accessCodeKey) {
    for (const { uid, code } of school.accessCodes) {
      const hash = crypto.createHmac('sha256', accessCodeKey).update(`code:${code}`).digest('hex');
      extra.push({ path: `access_codes/${uid}`, data: { hash, confirmed: true, issuedBy: 'mock-seed', issuedAt: new Date() } });
    }
  }
  const all = [...school.docs, ...extra];
  for (let i = 0; i < all.length; i += 400) {
    const batch = db.batch();
    for (const d of all.slice(i, i + 400)) batch.set(db.doc(d.path), d.data);
    await batch.commit();
    console.log(`Firestore: ${Math.min(i + 400, all.length)} / ${all.length} documents`);
  }
}

// ----------------------------------------------------------------- the main

function report(school) {
  const byTop = {};
  for (const d of school.docs) byTop[d.path.split('/')[0]] = (byTop[d.path.split('/')[0]] || 0) + 1;
  console.log(`Auth accounts: ${school.users.length}`);
  console.log(`Firestore documents: ${school.docs.length}`);
  for (const [k, v] of Object.entries(byTop).sort()) console.log(`  ${k}: ${v}`);
  console.log(`Classes: ${school.classes.length}, students: ${school.students.length}, subjects: ${school.subjects.length}, tutor assignments: ${school.assignments.length}`);
}

async function main() {
  const args = process.argv.slice(2);
  const dry = args.includes('--dry-run');
  const projectId = args.find((a) => !a.startsWith('--'));
  const password = process.env.MOCK_PASSWORD || '@Staff2026';
  const studentPassword = process.env.MOCK_STUDENT_PASSWORD || '@Student2026';
  if (password.length < 8 || studentPassword.length < 8) { console.error('Mock passwords must be at least 8 characters.'); process.exit(1); }
  const key = process.env.ACCESS_CODE_KEY || '';
  // --per-class=43 makes about 1,200 students, to try the app at a real school's size.
  const perClassArg = args.find((a) => a.startsWith('--per-class='));
  // --no-students: staff, tutors, classes and subjects only, so students can be added by hand.
  const perClass = args.includes('--no-students') ? 0 : perClassArg ? Number(perClassArg.split('=')[1]) : STUDENTS_PER_CLASS;
  if (!Number.isInteger(perClass) || (perClass !== 0 && perClass < 10) || perClass > 120) { console.error('--per-class must be a whole number from 10 to 120 (or use --no-students).'); process.exit(1); }
  const school = buildMockSchool({ password, studentPassword, codes: Boolean(key), perClass });
  const problems = checkSchool(school);
  if (problems.length) { console.error('The mock school is not whole:\n' + problems.join('\n')); process.exit(1); }
  report(school);
  if (dry) return;
  if (!projectId) { console.error('Usage: node tool/seed_mock_school.js <project-id> [--yes] | --dry-run'); process.exit(1); }
  if (!args.includes('--yes')) {
    console.log(`Pushing to ${projectId} in 5 seconds. Ctrl-C to stop.`);
    await new Promise((r) => setTimeout(r, 5000));
  }
  await push(projectId, school, key);

  console.log('\nMock logins (email / staff password ' + password + ', student password ' + studentPassword + '):');
  for (const l of school.logins.filter((x) => !/^Tutor|applicant|^Student/i.test(x.role))) console.log(`  ${l.role.padEnd(22)} ${l.email}   ${l.name}`);
  const firstStudent = school.logins.find((l) => l.role === 'Student');
  if (firstStudent) console.log('  Students: sign in with the admission number, e.g. ' + firstStudent.email + ' (the first of every class)');
  else console.log('  No mock students: add them yourself.');
  console.log('  Tutors: mock tutor emails are in Authentication; first tutor: ' + school.logins.find((l) => l.role === 'Tutor').email);
  if (school.accessCodes.length) {
    console.log('\nAccess codes (staff and tutors, confirmed):');
    const byUid = new Map(school.users.map((u) => [u.uid, u.email]));
    for (const { uid, code } of school.accessCodes.slice(0, 14)) console.log(`  ${byUid.get(uid).padEnd(44)} ${code}`);
  }
  console.log('\nTo remove all of it, run the Reset Firebase data workflow.');
}

module.exports = { buildMockSchool, checkSchool, TRACKS };
if (require.main === module) main().catch((e) => { console.error(e); process.exit(1); });
