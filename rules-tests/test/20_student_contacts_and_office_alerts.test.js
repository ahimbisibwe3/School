'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, serverTimestamp } = require('firebase/firestore');
const { as, anon } = require('./_helpers');

describe('shared student contacts and office alerts', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const contact = (uid, extra = {}) => ({
    phone: '0772000111', email: 'parent@example.com', guardianPhone: '0701000222',
    ...stamp(uid), ...extra,
  });
  const alert = (from, to, uid, extra = {}) => ({
    fromOffice: from, toOffice: to, key: 'PN12345',
    summary: 'Phone changed', by: uid, byName: 'Someone',
    at: serverTimestamp(), seen: false, ...extra,
  });
  const path = 'student_contacts/PN12345';

  it('registrar and bursar write the same contact record; others cannot', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), path), contact('bursar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), path), contact('registrar1', { phone: '0772999999' })));
    await assertFails(setDoc(doc(as('tutor1'), path), contact('tutor1')));
    await assertFails(setDoc(doc(as('principal1'), path), contact('principal1')));
    await assertFails(setDoc(doc(anon(), path), contact('bursar1')));
  });

  it('rejects unknown fields, long values and a missing stamp', async () => {
    await assertFails(setDoc(doc(as('bursar1'), path), contact('bursar1', { grade: 'A' })));
    await assertFails(setDoc(doc(as('bursar1'), path), contact('bursar1', { phone: '1'.repeat(31) })));
    await assertFails(setDoc(doc(as('bursar1'), path), { phone: '0772000111' }));
  });

  it('registrar, bursar and principal read it; tutors and the public do not', async () => {
    await setDoc(doc(as('bursar1'), path), contact('bursar1'));
    await assertSucceeds(getDoc(doc(as('registrar1'), path)));
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertSucceeds(getDoc(doc(as('principal1'), path)));
    await assertSucceeds(getDoc(doc(as('deputy1'), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
    await assertFails(getDoc(doc(anon(), path)));
  });

  it('an assistant writes only while Auto-verify is on (default: on)', async () => {
    await assertSucceeds(setDoc(doc(as('bursarasst1'), path), contact('bursarasst1')));
    await assertSucceeds(setDoc(doc(as('regasst1'), path), contact('regasst1')));
  });

  it('an alert goes from the writing office to the other one only', async () => {
    const a = 'office_alerts/a1';
    await assertSucceeds(setDoc(doc(as('bursar1'), a), alert('bursar', 'registrar', 'bursar1')));
    await assertFails(setDoc(doc(as('bursar1'), 'office_alerts/a2'), alert('registrar', 'bursar', 'bursar1')));
    await assertFails(setDoc(doc(as('bursar1'), 'office_alerts/a3'), alert('bursar', 'bursar', 'bursar1')));
    await assertFails(setDoc(doc(as('bursar1'), 'office_alerts/a4'), alert('bursar', 'registrar', 'registrar1')));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'office_alerts/a5'), alert('registrar', 'bursar', 'registrar1')));
    await assertFails(setDoc(doc(as('tutor1'), 'office_alerts/a6'), alert('registrar', 'bursar', 'tutor1')));
  });

  it('only the receiving office reads and marks an alert seen', async () => {
    const a = 'office_alerts/b1';
    await setDoc(doc(as('bursar1'), a), alert('bursar', 'registrar', 'bursar1'));
    await assertSucceeds(getDoc(doc(as('registrar1'), a)));
    await assertSucceeds(getDoc(doc(as('regasst1'), a)));
    await assertSucceeds(getDoc(doc(as('principal1'), a)));
    await assertFails(getDoc(doc(as('bursar1'), a)));
    await assertFails(updateDoc(doc(as('bursar1'), a), { seen: true }));
    await assertFails(updateDoc(doc(as('registrar1'), a), { summary: 'edited' }));
    await assertSucceeds(updateDoc(doc(as('registrar1'), a), { seen: true }));
  });

  it('fee_status: only the bursar side writes; registrar reads, amounts impossible', async () => {
    const st = (uid, extra = {}) => ({ statuses: { Y1S1: 'cleared' }, ...stamp(uid), ...extra });
    await assertSucceeds(setDoc(doc(as('bursar1'), 'fee_status/N_ADM_001'), st('bursar1')));
    await assertFails(setDoc(doc(as('registrar1'), 'fee_status/N_ADM_001'), st('registrar1')));
    await assertFails(setDoc(doc(as('bursar1'), 'fee_status/N_ADM_002'), st('bursar1', { balance: 5 })));
    await assertFails(setDoc(doc(as('bursar1'), 'fee_status/N_ADM_003'), st('bursar1', { guardians: ['John Okot'] })));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'fee_status/N_ADM_001')));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'fee_status/N_ADM_001')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'fee_status/N_ADM_001')));
    await assertFails(getDoc(doc(as('tutor1'), 'fee_status/N_ADM_001')));
    await assertFails(getDoc(doc(anon(), 'fee_status/N_ADM_001')));
  });
});
