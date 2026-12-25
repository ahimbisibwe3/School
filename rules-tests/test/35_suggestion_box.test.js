'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, getDocs, collection, query, where } = require('firebase/firestore');
const { env, as, anon } = require('./_helpers');

// The suggestion box: read only by the person written to; the Worker writes.
describe('suggestion box', () => {
  const sug = (toRole, toUid) => ({
    fromUid: 'stu1', fromKind: 'student', fromName: 'S', toUid, toRole, toName: 'X',
    subject: 'Hi', body: 'B', status: 'open', createdAt: new Date(),
  });
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'suggestions/toReg'), sug('registrar', 'registrar1'));
      await setDoc(doc(db, 'suggestions/toPrin'), sug('principal', 'principal1'));
      await setDoc(doc(db, 'suggestions/toDep'), sug('deputyPrincipal', 'deputy1'));
      await setDoc(doc(db, 'suggestions/toTutor'), sug('tutor', 'tutor1'));
      await setDoc(doc(db, 'suggestions/toReg/replies/r1'), { fromKind: 'staff', fromName: 'R', body: 'ok', createdAt: new Date() });
    });
  });

  it('each person reads only what was written to them', async () => {
    await assertSucceeds(getDoc(doc(as('registrar1'), 'suggestions/toReg')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'suggestions/toPrin')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'suggestions/toDep')));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'suggestions/toTutor')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'suggestions/toReg/replies/r1')));
    // Principal-level people do not see each other's.
    await assertFails(getDoc(doc(as('deputy1'), 'suggestions/toPrin')));
    await assertFails(getDoc(doc(as('principal1'), 'suggestions/toDep')));
    await assertFails(getDoc(doc(as('principal1'), 'suggestions/toReg')));
    await assertFails(getDoc(doc(as('tutor3'), 'suggestions/toTutor')));
  });

  it('a registrar assistant reads the Registrar\'s box only while Auto-verify is on', async () => {
    await assertSucceeds(getDoc(doc(as('regasst1'), 'suggestions/toReg')));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar: false });
    });
    await assertFails(getDoc(doc(as('regasst1'), 'suggestions/toReg')));
    await assertFails(getDoc(doc(as('regasst1'), 'suggestions/toPrin')));
  });

  it('directors, the bursar and signed-out people read nothing', async () => {
    for (const uid of ['director1', 'bursar1', 'bursarasst1', 'askari1']) {
      for (const id of ['toReg', 'toPrin', 'toDep', 'toTutor']) {
        await assertFails(getDoc(doc(as(uid), `suggestions/${id}`)));
      }
    }
    await assertFails(getDoc(doc(anon(), 'suggestions/toReg')));
    await assertFails(getDocs(collection(as('director1'), 'suggestions')));
  });

  it('the inbox queries work for the person written to', async () => {
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'suggestions'), where('toRole', '==', 'registrar'))));
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'suggestions'), where('toUid', '==', 'tutor1'), where('toRole', '==', 'tutor'))));
    await assertSucceeds(getDocs(query(collection(as('principal1'), 'suggestions'), where('toUid', '==', 'principal1'), where('toRole', '==', 'principal'))));
  });

  it('nobody writes from the app', async () => {
    for (const uid of ['registrar1', 'principal1', 'tutor1', 'director1', 'stu1']) {
      await assertFails(setDoc(doc(as(uid), 'suggestions/new1'), sug('registrar', 'registrar1')));
      await assertFails(updateDoc(doc(as(uid), 'suggestions/toReg'), { status: 'resolved' }));
      await assertFails(deleteDoc(doc(as(uid), 'suggestions/toReg')));
      await assertFails(setDoc(doc(as(uid), 'suggestions/toReg/replies/r2'), { body: 'x' }));
    }
  });
});
