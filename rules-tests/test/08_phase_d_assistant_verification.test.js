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
  it('assistants write directly while Auto-verify is on or unset', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(feeStatus('bursarasst1'));
    await switches({ registrar: true });
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(feeStatus('bursarasst1'));
  });
  it('switching Registrar Auto-verify off stops only Registrar assistants', async () => {
    await switches({ registrar: false });
    await assertFails(attendance('regasst1'));
    await assertSucceeds(attendance('registrar1'));
    await assertSucceeds(feeStatus('bursarasst1'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'coursework/c1')));
  });
  it('switching Bursar Auto-verify off stops only Bursar assistants', async () => {
    await switches({ bursar: false });
    await assertFails(feeStatus('bursarasst1'));
    await assertSucceeds(feeStatus('bursar1'));
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(getDoc(doc(as('bursarasst1'), 'fee_numbers/PN12345')));
  });
  it('each senior changes only their own switch', async () => {
    const set = (uid, data) =>
      setDoc(doc(as(uid), 'settings/autoVerify'), { ...data, ...stamp(uid) }, { merge: true });
    await assertSucceeds(set('registrar1', { registrar: false }));
    await assertSucceeds(set('bursar1', { bursar: false }));
    await assertSucceeds(set('registrar1', { registrar: true }));
    await assertFails(set('registrar1', { bursar: true }));
    await assertFails(set('bursar1', { registrar: false }));
    await assertFails(set('registrar1', { registrar: 'no' }));
    for (const uid of ['regasst1', 'bursarasst1', 'principal1', 'tutor1', 'registrar2']) {
      await assertFails(set(uid, { registrar: false }));
    }
    await assertSucceeds(getDoc(doc(as('regasst1'), 'settings/autoVerify')));
    await assertFails(getDoc(doc(as('tutor1'), 'settings/autoVerify')));
    await assertFails(getDoc(doc(anon(), 'settings/autoVerify')));
  });
  it('a first write cannot set the other senior\'s switch', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'settings/autoVerify'),
      { registrar: false, bursar: false, ...stamp('registrar1') }));
  });
});
