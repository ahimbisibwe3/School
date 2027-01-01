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
  it('the Registrar sends a student home, with the log line in the same batch', async () => {
    const db = as('registrar1');
    const b = writeBatch(db);
    b.update(doc(db, 'students/old1'), { suspension: terms() });
    b.set(doc(db, logPath()), line());
    await assertSucceeds(b.commit());
    await env.withSecurityRulesDisabled(async (ctx) => {
      const s = (await getDoc(doc(ctx.firestore(), 'students/old1'))).data();
      require('assert').strictEqual(s.status, 'active');
    });
  });
  it('the terms are checked: reason, days, date, who comes and what to bring', async () => {
    const db = as('registrar1');
    for (const bad of [
      terms({ reason: 'x' }), terms({ days: 0 }), terms({ days: 366 }),
      terms({ days: 2.5 }), terms({ returnDate: '12 Jan' }),
      terms({ accompaniedBy: '' }), terms({ bring: 'a'.repeat(501) }),
      terms({ extra: 'no' }),
    ]) {
      await assertFails(updateDoc(doc(db, 'students/old1'), { suspension: bad }));
    }
    const missing = terms();
    delete missing.bring;
    await assertFails(updateDoc(doc(db, 'students/old1'), { suspension: missing }));
  });
  it('an assistant, the Bursar, the Principal and the student cannot set or end it', async () => {
    for (const uid of ['regasst1', 'bursar1', 'principal1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/old1'), { suspension: terms() }));
    }
    await assertFails(updateDoc(doc(student('stu1'), 'students/old1'), { suspension: terms() }));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'students/old1'), {
        suspension: { reason: 'Fighting', days: 5, returnDate: '2027-01-12',
          accompaniedBy: 'Both parents', bring: 'A letter' },
      });
    });
    for (const uid of ['regasst1', 'bursar1', 'principal1']) {
      await assertFails(updateDoc(doc(as(uid), 'students/old1'), { suspension: deleteField() }));
    }
    const db = as('registrar1');
    const b = writeBatch(db);
    b.update(doc(db, 'students/old1'), { suspension: deleteField() });
    b.set(doc(db, logPath('end')), {
      kind: 'ended', studentName: 'Old', admissionNumber: 'ADM-JULY25-DNE-001',
      createdBy: 'registrar1', createdAt: serverTimestamp(),
    });
    await assertSucceeds(b.commit());
  });
  it('the log is read by the Registrar side and Principal level, and never changed', async () => {
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), logPath('old'))));
    }
    for (const uid of ['bursar1', 'tutor1']) {
      await assertFails(getDoc(doc(as(uid), logPath('old'))));
    }
    await assertFails(getDoc(doc(student('stu1'), logPath('old'))));
    await assertFails(updateDoc(doc(as('registrar1'), logPath('old')), { kind: 'suspended' }));
    await assertFails(deleteDoc(doc(as('registrar1'), logPath('old'))));
  });
});
