'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch, deleteField, serverTimestamp, Timestamp } = require('firebase/firestore');
const { env, as, student } = require('./_helpers');

// A student sent home stays Active: the terms ride on the record, and every
// change has a line in the suspension log.
describe('suspension', () => {
  const terms = (extra = {}) => ({
    reason: 'Fighting in the dormitory', days: 5, returnDate: '2027-01-12',
    accompaniedBy: 'Both parents', bring: 'Two reams, a broom and a letter',
    at: serverTimestamp(), ...extra,
  });
  const line = (extra = {}) => ({
    kind: 'suspended', studentName: 'Old', admissionNumber: 'ADM-JULY25-DNE-001',
    reason: 'Fighting in the dormitory', days: 5, returnDate: '2027-01-12',
    accompaniedBy: 'Both parents', bring: 'Two reams, a broom and a letter',
    createdBy: 'registrar1', createdAt: serverTimestamp(), ...extra,
  });
  const logPath = (id = 'e1') => `student_suspensions/old1/events/${id}`;
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'students/old1'), {
        personId: 'old1', admissionNumber: 'ADM-JULY25-DNE-001', name: 'Old',
        status: 'active', intake: 'JULY25',
        programType: 'diplomaExtensionNursing', year: 1, semester: 1,
        admittedAt: Timestamp.now(),
      });
      await setDoc(doc(ctx.firestore(), logPath('old')), {
        kind: 'ended', studentName: 'Old', admissionNumber: 'ADM-JULY25-DNE-001',
        createdBy: 'registrar1', createdAt: new Date(),
      });
    });
  });
  it('only the Registrar writes a log line, and it must be well formed', async () => {
    await assertFails(setDoc(doc(as('regasst1'), logPath()), line()));
    await assertFails(setDoc(doc(as('principal1'), logPath()), line()));
    await assertFails(setDoc(doc(as('registrar1'), logPath()), line({ createdBy: 'someone' })));
    await assertFails(setDoc(doc(as('registrar1'), logPath()), line({ days: 0 })));
    await assertFails(setDoc(doc(as('registrar1'), logPath()), line({ kind: 'other' })));
    await assertSucceeds(setDoc(doc(as('registrar1'), logPath()), line()));
  });
});
