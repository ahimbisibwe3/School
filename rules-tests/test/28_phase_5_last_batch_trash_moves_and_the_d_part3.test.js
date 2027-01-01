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
