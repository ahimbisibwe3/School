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

describe('the Principal\'s Auto-verify and the Deputy', () => {
  const turn = (by, on) => setDoc(doc(as(by), 'settings/autoVerify'),
    { principal: on, updatedBy: by, updatedAt: serverTimestamp() }, { merge: true });
  const suspend = (by) => updateDoc(doc(as(by), 'staff/bursar1'),
    { status: 'suspended', suspendedRank: 2, updatedBy: by, updatedAt: serverTimestamp() });
  const request = (by, senior = 'principal') => setDoc(doc(as(by), 'pending_actions/dep1'), {
    senior, type: 'staff.status', target: 'bursar1', summary: 'Suspend Bursar',
    payload: { staffId: 'bursar1', status: 'suspended' }, requestedBy: by,
    requestedByName: 'Deputy', status: 'pending', reason: '',
    createdAt: serverTimestamp(), decidedBy: null, decidedAt: null,
  });

  it('nobody sets a Principal switch any more', async () => {
    await assertFails(turn('principal1', false));
    await assertFails(turn('deputy1', false));
    await assertFails(turn('registrar1', false));
  });

  it('on by default: the Deputy writes directly', async () => {
    await assertSucceeds(suspend('deputy1'));
  });

  it('the Deputy writes at once, like the Principal', async () => {
    await assertSucceeds(suspend('deputy1'));
    await assertSucceeds(suspend('principal1'));
  });
});
