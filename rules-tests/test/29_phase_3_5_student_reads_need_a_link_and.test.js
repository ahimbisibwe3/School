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
  deleteField,
  Bytes,
} = require('firebase/firestore');
const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 3.5, student reads need a link (there is no PIN any more)', () => {
  const READ_PATHS = [
    'students/stu1',
    'student_numbers/ABC_1',
    'student_results/ABC_1',
    'student_discipline/ABC_1',
    'student_placements/ABC_1',
    'student_attendance/ABC_1',
  ];
  const OTHER_PATHS = READ_PATHS.map((p) => p.replace('stu1', 'stu2').replace('ABC_1', 'OTHER_2'));
  // Open to staff, tutors and any student with a live PIN session.
  const SHARED_PATHS = ['subjects/s1', 'content_items/existing1', 'topic_progress/s1', 'settings/studentNumber'];
  const future = () => Math.floor(Date.now() / 1000) + 3600;
  const past = () => Math.floor(Date.now() / 1000) - 60;

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'students/stu2'), { studentNumber: 'OTHER/2', name: 'Other', status: 'active' });
      await setDoc(doc(db, 'student_links/lk1'), {
        studentId: 'stu1', studentNumber: 'ABC/1', studentKey: 'ABC_1', linkedAt: new Date(),
      });
      await setDoc(doc(db, 'student_links/lk2'), {
        studentId: 'stu2', studentNumber: 'OTHER/2', studentKey: 'OTHER_2', linkedAt: new Date(),
      });
      for (const [n, id] of [['ABC_1', 'stu1'], ['OTHER_2', 'stu2']]) {
        await setDoc(doc(db, `student_numbers/${n}`), { studentNumber: n, studentId: id });
        await setDoc(doc(db, `student_results/${n}`), { studentNumber: n, subjects: {} });
        await setDoc(doc(db, `student_discipline/${n}`), { studentNumber: n, cases: {} });
        await setDoc(doc(db, `student_placements/${n}`), { studentNumber: n, placements: {} });
        await setDoc(doc(db, `student_attendance/${n}`), { studentNumber: n, units: {} });
      }
      await setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 40 });
      await setDoc(doc(db, 'settings/studentNumber'), { formats: [{ pattern: 'N#' }] });
    });
  });

  const get = (db, p) => getDoc(doc(db, p));

  it('a linked student reads their own records', async () => {
    for (const p of READ_PATHS) await assertSucceeds(get(student('lk1'), p));
  });

  it('and nobody else\u2019s', async () => {
    for (const p of OTHER_PATHS) await assertFails(get(student('lk1'), p));
    for (const p of READ_PATHS) await assertFails(get(student('lk2'), p));
  });

  it('a linked account needs no PIN claim: any claim value reads the same', async () => {
    for (const db of [student('lk1', null), student('lk1', 0), student('lk1', past()), student('lk1', 'soon')]) {
      for (const p of [...READ_PATHS.slice(0, 1), ...SHARED_PATHS]) await assertSucceeds(get(db, p));
    }
  });

  it('an account with no link reads nothing', async () => {
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(student('no-link'), p));
  });

  it('a staff or tutor account with a PIN claim but no link gains nothing on student records', async () => {
    for (const uid of ['tutor1', 'director1']) {
      for (const p of READ_PATHS) await assertFails(get(student(uid), p));
    }
  });

  it('a signed-out visitor reads none of them', async () => {
    for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(anon(), p));
  });

  it('subjects, files, progress and the number formats open to a linked student', async () => {
    for (const p of SHARED_PATHS) await assertSucceeds(get(student('lk1'), p));
    for (const p of SHARED_PATHS) await assertSucceeds(get(student('lk2'), p));
  });

  it('the Registrar side and Principal level read every student record by key', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      for (const p of [...READ_PATHS, ...OTHER_PATHS, ...SHARED_PATHS]) {
        await assertSucceeds(get(as(uid), p));
      }
    }
  });

  it('the Bursar side looks students up by number and reads the number format only', async () => {
    const lookup = ['students/stu1', 'student_numbers/ABC_1', 'students/stu2', 'settings/studentNumber'];
    for (const uid of ['bursar1', 'bursarasst1']) {
      for (const p of lookup) await assertSucceeds(get(as(uid), p));
      for (const p of ['student_results/ABC_1', 'student_discipline/ABC_1',
        'student_placements/ABC_1', 'student_attendance/ABC_1',
        'subjects/s1', 'content_items/existing1', 'topic_progress/s1']) {
        await assertFails(get(as(uid), p));
      }
    }
  });

  it('custom staff read no student record', async () => {
    for (const uid of ['askari1', 'publisher1']) {
      for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(as(uid), p));
    }
  });

  it('active tutors read subjects, files, progress and formats but no student record', async () => {
    for (const p of SHARED_PATHS) await assertSucceeds(get(as('tutor1'), p));
    for (const p of READ_PATHS) await assertFails(get(as('tutor1'), p));
  });

  it('suspended tutors and Directors read neither', async () => {
    for (const uid of ['tutor2', 'director1', 'registrar2', 'regasst2']) {
      for (const p of [...READ_PATHS, ...SHARED_PATHS]) await assertFails(get(as(uid), p));
    }
  });

  it('a student lists nothing and writes nothing', async () => {
    const db = student('lk1');
    for (const c of ['students', 'student_numbers', 'student_results', 'student_attendance',
      'student_discipline', 'student_placements']) {
      await assertFails(getDocs(collection(db, c)));
    }
    await assertFails(updateDoc(doc(db, 'students/stu1'), { name: 'Changed' }));
    await assertFails(setDoc(doc(db, 'student_results/ABC_1'), { studentNumber: 'ABC/1', subjects: {}, updatedBy: 'lk1', updatedAt: serverTimestamp() }));
    await assertFails(deleteDoc(doc(db, 'student_numbers/ABC_1')));
    await assertFails(updateDoc(doc(db, 'student_links/lk1'), { studentKey: 'OTHER_2' }));
    await assertFails(setDoc(doc(db, 'subjects/new'), subject));
    await assertFails(setDoc(doc(db, 'topic_progress/s1'), { subjectId: 's1', percent: 100 }));
  });

  it('unlinking ends access at once, even with a live PIN session', async () => {
    await assertSucceeds(get(student('lk1'), 'students/stu1'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), 'student_links/lk1'));
    });
    await assertFails(get(student('lk1'), 'students/stu1'));
  });

  it('a student still reads their own link before the PIN is set', async () => {
    await assertSucceeds(get(student('lk1', null), 'student_links/lk1'));
    await assertFails(get(student('lk1', null), 'student_links/lk2'));
  });
});

describe('account type (staff or student)', () => {
  const apply = (uid) => setDoc(doc(env.authenticatedContext(uid, { email: `${uid}@example.com` }).firestore(), `tutors/${uid}`),
    { name: 'New Tutor', email: `${uid}@example.com`, status: 'pending' });

  it('only a recorded staff account can register as a tutor', async () => {
    await assertFails(apply('nokind'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'account_kinds/astudent'), { kind: 'student' });
    });
    await assertFails(apply('astudent'));
    await assertSucceeds(apply('newtutor'));
  });

  it('no app reads or writes the type or device records', async () => {
    const db = as('principal1');
    await assertFails(getDoc(doc(db, 'account_kinds/newtutor')));
    await assertFails(setDoc(doc(db, 'account_kinds/principal1'), { kind: 'student' }));
    await assertFails(getDoc(doc(db, 'device_kinds/abc')));
    await assertFails(setDoc(doc(db, 'device_kinds/abc'), { kind: 'staff' }));
  });
});

describe('staff and tutor profiles', () => {
  const profile = (extra = {}) => ({ phone: '0700000000', updatedAt: serverTimestamp(), ...extra });
  const photo = (size = 10) => Bytes.fromUint8Array(new Uint8Array(size));
  const ref = (who, uid) => doc(as(who), `profiles/${uid}`);
  const seed = (uid) => env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `profiles/${uid}`),
      { phone: '1', photo: photo(), updatedAt: new Date() });
  });

  it('everyone writes only their own, within the size cap', async () => {
    for (const uid of ['principal1', 'registrar1', 'bursar1', 'askari1', 'tutor1']) {
      await assertSucceeds(setDoc(ref(uid, uid), profile({ photo: photo() })));
    }
    await assertFails(setDoc(ref('registrar1', 'bursar1'), profile()));
    await assertFails(setDoc(ref('bursar1', 'bursar1'), profile({ photo: photo(204801) })));
    await assertFails(setDoc(ref('bursar1', 'bursar1'), profile({ role: 'x' })));
    await assertFails(setDoc(ref('tutor2', 'tutor2'), profile()));
    await assertFails(setDoc(ref('tutorP', 'tutorP'), profile()));
    await assertFails(setDoc(ref('stranger', 'stranger'), profile()));
  });

  it('each reader group sees only what it should', async () => {
    await seed('bursar1');
    await seed('tutor1');
    for (const who of ['bursar1', 'principal1', 'deputy1', 'director1']) {
      await assertSucceeds(getDoc(ref(who, 'bursar1')));
    }
    await assertSucceeds(getDoc(ref('registrar1', 'tutor1')));
    await assertFails(getDoc(ref('registrar1', 'bursar1')));
    await assertFails(getDoc(ref('askari1', 'tutor1')));
    await assertFails(getDoc(ref('tutor1', 'bursar1')));
    await assertFails(getDocs(collection(as('principal1'), 'profiles')));
  });

  it('nobody but the owner can remove or change a photo', async () => {
    await seed('tutor1');
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'director1']) {
      await assertFails(updateDoc(ref(uid, 'tutor1'), { photo: deleteField(), updatedAt: serverTimestamp() }));
      await assertFails(updateDoc(ref(uid, 'tutor1'), { phone: '2', updatedAt: serverTimestamp() }));
      await assertFails(updateDoc(ref(uid, 'tutor1'), { photo: photo(), updatedAt: serverTimestamp() }));
    }
  });
});

describe('Phase 5, student photos', () => {
  const KEY = 'ABC_1';
  const photo = (size = 10) => Bytes.fromUint8Array(new Uint8Array(size));
  const own = (size) => ({ photo: photo(size), updatedAt: serverTimestamp() });
  const at = (db) => doc(db, `student_profiles/${KEY}`);
  const down = () => ({ photo: deleteField(), removed: true, updatedAt: serverTimestamp() });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'student_links/lk1'), { studentId: 'stu1', studentNumber: 'ABC/1', studentKey: KEY, linkedAt: new Date() });
      await setDoc(doc(db, 'student_links/lk2'), { studentId: 'stu2', studentNumber: 'OTHER/2', studentKey: 'OTHER_2', linkedAt: new Date() });
    });
  });

  it('only the linked student sets their own photo', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const db of [student('lk2'), as('registrar1'), as('tutor1'), anon()]) {
      await assertFails(setDoc(at(db), own()));
    }
  });

  it('refuses a photo over 200 KB or an extra field', async () => {
    await assertFails(setDoc(at(student('lk1')), own(204801)));
    await assertFails(setDoc(at(student('lk1')), { ...own(), removed: false }));
    await assertSucceeds(setDoc(at(student('lk1')), own(204800)));
  });

  it('is read by the student, Registrar side and Principal level, nobody else', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const db of [student('lk1'), as('registrar1'), as('regasst1'), as('principal1'), as('deputy1')]) {
      await assertSucceeds(getDoc(at(db)));
    }
    for (const db of [student('lk2'), as('tutor1'), as('bursar1'), as('director1'), as('askari1'), anon()]) {
      await assertFails(getDoc(at(db)));
    }
    await assertFails(getDocs(collection(as('registrar1'), 'student_profiles')));
  });

  it('cannot be taken down by anyone but the student', async () => {
    await assertSucceeds(setDoc(at(student('lk1')), own()));
    for (const uid of ['registrar1', 'regasst1', 'deputy1', 'principal1', 'director1', 'tutor1', 'bursar1']) {
      await assertFails(updateDoc(at(as(uid)), down()));
    }
    await assertSucceeds(setDoc(at(student('lk1')), { updatedAt: serverTimestamp() }));
  });

  it('the official photo is the Registrar\u2019s, with the same size cap', async () => {
    const bio = (uid, size) => setDoc(doc(as(uid), `student_bio/${KEY}`),
      { dateOfBirth: '2005-01-31', officialPhoto: photo(size), updatedBy: uid, updatedAt: serverTimestamp() }, { merge: true });
    await assertSucceeds(bio('registrar1', 10));
    await assertFails(bio('registrar1', 204801));
    await assertFails(bio('bursar1', 10));
    await assertFails(setDoc(doc(student('lk1'), `student_bio/${KEY}`), { officialPhoto: photo() }));
  });
});
