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
  env,
  subject,
  newStaff,
  newPost,
  newTimetable,
  as,
  anon,
} = require('./_helpers');

describe('Bursar assistant (day-to-day work only)', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });

  it('reads fee records and saved tuition', async () => {
    const db = as('bursarasst1');
    await assertSucceeds(getDoc(doc(db, 'fee_numbers/PN12345')));
    await assertSucceeds(getDoc(doc(db, 'student_fees/x')));
    await assertSucceeds(getDoc(doc(db, 'class_tuition/certificateNursing_Y1S2')));
    await assertSucceeds(getDoc(doc(db, 'result_clearance/k1')));
  });

  it('saves a class setup while the Bursar\'s Auto-verify is on, not when it is off', async () => {
    const db = as('bursarasst1');
    const setup = {
      programType: 'certificateNursing', year: 1, semester: 2, tuition: 1500000, ...stamp('bursarasst1'),
    };
    await assertSucceeds(setDoc(doc(db, 'class_tuition/certificateNursing_Y1S2'), setup));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { bursar: false });
    });
    await assertFails(setDoc(doc(db, 'class_tuition/certificateNursing_Y1S2'), setup));
    // The Registrar's assistant never saves one.
    await assertFails(setDoc(doc(as('regasst1'), 'class_tuition/certificateNursing_Y1S2'), {
      ...setup, ...stamp('regasst1'),
    }));
  });

  it('cannot clear results (senior only)', async () => {
    const db = as('bursarasst1');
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
