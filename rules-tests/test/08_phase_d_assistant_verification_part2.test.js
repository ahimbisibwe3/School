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
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  basePost,
  as,
  anon,
} = require('./_helpers');

describe('Phase D: assistant verification', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const attendance = (uid) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'),
      { admissionNumber: 'ABC/1', units: {}, ...stamp(uid) });
  const feeStatus = (uid) =>
    setDoc(doc(as(uid), 'fee_status/N_ADM_001'), { statuses: { Y1S1: 'cleared' }, ...stamp(uid) });
  const proposal = (uid, name, senior, extra = {}) => ({
    senior, type: 'attendance.save', target: 'student_attendance/ABC_1',
    summary: 'Attendance for ABC/1', payload: { percent: 90 },
    requestedBy: uid, requestedByName: name, status: 'pending', reason: '',
    createdAt: serverTimestamp(), decidedBy: null, decidedAt: null, ...extra,
  });
  const propose = (uid = 'regasst1', name = 'RegAsst', senior = 'registrar', id = 'p1', extra = {}) =>
    setDoc(doc(as(uid), `pending_actions/${id}`), proposal(uid, name, senior, extra));
  const decide = (uid, status, reason = '', extra = {}) =>
    updateDoc(doc(as(uid), 'pending_actions/p1'),
      { status, reason, decidedBy: uid, decidedAt: serverTimestamp(), ...extra });
  it('only a matching assistant proposes, truthfully', async () => {
    await assertSucceeds(propose());
    await assertSucceeds(propose('bursarasst1', 'BursarAsst', 'bursar', 'p2'));
    await assertFails(propose('bursarasst1', 'BursarAsst', 'registrar', 'x1'));
    await assertFails(propose('regasst1', 'RegAsst', 'bursar', 'x2'));
    await assertFails(propose('askari1', 'Askari', 'registrar', 'x3'));
    await assertFails(propose('regasst2', 'RegAsstOff', 'registrar', 'x4'));
    await assertFails(propose('regasst1', 'Someone Else', 'registrar', 'x5'));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x6', { requestedBy: 'registrar1' }));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x7', { status: 'approved' }));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x8', { extra: 1 }));
  });
  it('the senior approves once; nobody else decides', async () => {
    await propose();
    for (const uid of ['regasst1', 'bursar1', 'principal1', 'tutor1']) {
      await assertFails(decide(uid, 'approved'));
    }
    await assertSucceeds(decide('registrar1', 'approved'));
    await assertFails(decide('registrar1', 'rejected', 'Changed my mind'));
    await assertFails(deleteDoc(doc(as('registrar1'), 'pending_actions/p1')));
  });
  it('a rejection needs a reason and the payload cannot change', async () => {
    await propose();
    await assertFails(decide('registrar1', 'rejected'));
    await assertFails(decide('registrar1', 'approved', '', { payload: { percent: 1 } }));
    await assertFails(updateDoc(doc(as('regasst1'), 'pending_actions/p1'), { payload: { percent: 1 } }));
    await assertSucceeds(decide('registrar1', 'rejected', 'Wrong class'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'pending_actions/p1')));
  });
  it('people list only what concerns them', async () => {
    await propose();
    const all = (uid, ...filters) =>
      getDocs(query(collection(as(uid), 'pending_actions'), ...filters));
    await assertSucceeds(all('registrar1', where('senior', '==', 'registrar')));
    await assertSucceeds(all('regasst1', where('requestedBy', '==', 'regasst1')));
    await assertFails(all('bursar1', where('senior', '==', 'registrar')));
    await assertFails(all('bursarasst1', where('requestedBy', '==', 'regasst1')));
    await assertFails(all('regasst1'));
  });
});
