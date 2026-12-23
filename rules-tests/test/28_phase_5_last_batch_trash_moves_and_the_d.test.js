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
  writeBatch,
} = require('firebase/firestore');
const {
  env,
  subject,
  newPost,
  ttBase,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase 5, last batch: Trash moves and the Deputy\'s posts', () => {
  const stamp = (uid) => ({ deletedBy: uid, deletedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  // Moves [path] to Trash in one batch, as the app does.
  const trash = (uid, kind, path, snapshot) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(collection(db, 'trash')),
      { kind, label: 'Item', originalPath: path, snapshot, ...stamp(uid) });
    batch.delete(doc(db, path));
    return batch.commit();
  };
  const seed = async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'subjects/s1'), subject);
      await setDoc(doc(db, 'tutor_assignments/tutor1_s1'), { tutorId: 'tutor1', subjectId: 's1' });
      await setDoc(doc(db, 'timetables/tt_draft'), { ...ttBase('registrar1'), status: 'draft', createdBy: 'registrar1' });
    });
  };
  const things = [
    ['subject', 'subjects/s1', subject],
    ['tutor_assignment', 'tutor_assignments/tutor1_s1', { tutorId: 'tutor1', subjectId: 's1' }],
    ['timetable', 'timetables/tt_draft', { title: 'x' }],
  ];

  beforeEach(seed);

  it('an assistant moves a subject, an assignment and a timetable to Trash while Auto-verify is on', async () => {
    for (const [kind, path, snapshot] of things) {
      await assertSucceeds(trash('regasst1', kind, path, snapshot));
    }
  });

  it('with the Registrar\'s Auto-verify off, an assistant moves nothing; the Registrar still can', async () => {
    await switches({ registrar: false });
    for (const [kind, path, snapshot] of things) {
      await assertFails(trash('regasst1', kind, path, snapshot));
    }
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject));
  });

  it('an assistant still cannot read or empty Trash, and the Trash rules still hold for the move', async () => {
    await assertSucceeds(trash('regasst1', 'subject', 'subjects/s1', subject));
    await assertFails(getDocs(collection(as('regasst1'), 'trash')));
    // A move to the wrong path for its kind is refused, for an assistant too.
    await assertFails(trash('regasst1', 'timetable', 'tutor_assignments/tutor1_s1', { tutorId: 'tutor1' }));
  });

  describe('the Deputy\'s posts', () => {
    const post = (status) => setDoc(doc(as('deputy1'), `public_posts/dp-${status}`),
      newPost('deputy1', 'Deputy', 'deputyPrincipal', status));

    it('go live while the Principal\'s Auto-verify is on or unset, and cannot be saved pending', async () => {
      await assertSucceeds(post('published'));
      await assertFails(post('pending'));
      await switches({ principal: true });
      await assertSucceeds(setDoc(doc(as('deputy1'), 'public_posts/dp2'),
        newPost('deputy1', 'Deputy', 'deputyPrincipal', 'published')));
    });

    it('are saved pending while it is off, and the Principal then publishes them', async () => {
      await switches({ principal: false });
      await assertFails(post('published'));
      await assertSucceeds(post('pending'));
      const review = (uid) => updateDoc(doc(as(uid), 'public_posts/dp-pending'),
        { status: 'published', reviewedBy: uid, reviewedAt: serverTimestamp() });
      await assertFails(review('deputy1'));
      await assertSucceeds(review('principal1'));
    });

    it('do not change how anyone else posts', async () => {
      await switches({ principal: false });
      await assertSucceeds(setDoc(doc(as('principal1'), 'public_posts/pr1'),
        newPost('principal1', 'Principal', 'principal', 'published')));
      await assertSucceeds(setDoc(doc(as('registrar1'), 'public_posts/rg1'),
        newPost('registrar1', 'Registrar', 'registrar', 'published')));
      await assertFails(setDoc(doc(as('registrar1'), 'public_posts/rg2'),
        newPost('registrar1', 'Registrar', 'registrar', 'pending')));
    });
  });
});

describe('Phase 2, student accounts: links, owners, PINs and attempt counters', () => {
  const NUMBER_KEY = 'N_ADM-JULY26-DNE-024';

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'student_links/stu-acct-1'), {
        studentId: 's1', admissionNumber: 'ADM-JULY26-DNE-024', admissionKey: NUMBER_KEY, linkedAt: new Date(),
      });
      await setDoc(doc(db, `student_link_owners/${NUMBER_KEY}`), { uid: 'stu-acct-1', linkedAt: new Date() });
      await setDoc(doc(db, 'student_pins/stu-acct-1'), { hash: 'a'.repeat(64), setAt: new Date() });
      await setDoc(doc(db, 'claim_attempts/uid_stu-acct-1_1'), { failures: 2 });
    });
  });

  const link = (db, uid = 'stu-acct-1') => getDoc(doc(db, `student_links/${uid}`));
  const owner = (db) => getDoc(doc(db, `student_link_owners/${NUMBER_KEY}`));

  it('a student reads only their own link', async () => {
    await assertSucceeds(link(as('stu-acct-1')));
    await assertFails(link(as('stu-acct-2')));
    // Their own, missing link reads fine: that is how the app learns "not linked yet".
    const own = await assertSucceeds(link(as('stu-acct-2'), 'stu-acct-2'));
    assert.strictEqual(own.exists(), false);
  });

  it('nobody signed out reads a link or an owner', async () => {
    await assertFails(link(anon()));
    await assertFails(owner(anon()));
  });

  it('the Registrar, assistants and Principal level read links and owners', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(link(as(uid)));
      await assertSucceeds(owner(as(uid)));
      await assertSucceeds(getDocs(collection(as(uid), 'student_links')));
    }
  });

  it('other staff, tutors and students do not read owners or list links', async () => {
    for (const uid of ['bursar1', 'askari1', 'tutor1', 'stu-acct-1', 'regasst2']) {
      await assertFails(owner(as(uid)));
      await assertFails(getDocs(collection(as(uid), 'student_links')));
    }
    await assertFails(link(as('bursar1')));
    await assertFails(link(as('tutor1')));
  });

  it('no app can create, change or delete a link or an owner', async () => {
    for (const uid of ['stu-acct-1', 'stu-acct-2', 'registrar1', 'principal1', 'deputy1']) {
      const db = as(uid);
      await assertFails(setDoc(doc(db, `student_links/${uid}`), {
        studentId: 's1', admissionNumber: 'ADM-JULY26-DNE-024', admissionKey: NUMBER_KEY, linkedAt: new Date(),
      }));
      await assertFails(updateDoc(doc(db, 'student_links/stu-acct-1'), { admissionKey: 'N_OTHER' }));
      await assertFails(deleteDoc(doc(db, 'student_links/stu-acct-1')));
      await assertFails(setDoc(doc(db, 'student_link_owners/N_NEW'), { uid }));
      await assertFails(updateDoc(doc(db, `student_link_owners/${NUMBER_KEY}`), { uid }));
      await assertFails(deleteDoc(doc(db, `student_link_owners/${NUMBER_KEY}`)));
    }
  });

  it('PIN hashes and attempt counters are closed to every app, even their owner', async () => {
    for (const uid of ['stu-acct-1', 'registrar1', 'principal1', 'deputy1', 'director1']) {
      const db = as(uid);
      await assertFails(getDoc(doc(db, 'student_pins/stu-acct-1')));
      await assertFails(setDoc(doc(db, 'student_pins/stu-acct-1'), { hash: 'b'.repeat(64) }));
      await assertFails(deleteDoc(doc(db, 'student_pins/stu-acct-1')));
      await assertFails(getDoc(doc(db, 'claim_attempts/uid_stu-acct-1_1')));
      await assertFails(setDoc(doc(db, 'claim_attempts/uid_stu-acct-1_1'), { failures: 0 }));
      await assertFails(deleteDoc(doc(db, 'claim_attempts/uid_stu-acct-1_1')));
    }
    await assertFails(getDoc(doc(anon(), 'student_pins/stu-acct-1')));
  });
});
