'use strict';
const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  writeBatch,
  query,
  where,
  deleteField,
  arrayUnion,
  arrayRemove,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('UHPAB results and the Bursar\'s permission', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const results = (uid) => ({ admissionNumber: 'ABC/1', units: {}, documents: {}, ...stamp(uid) });
  const clearance = (uid, allowed = true) => ({ admissionNumber: 'ABC/1', allowed, ...stamp(uid) });

  it('the registrar writes results; principal level reads them', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'), results('registrar1')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'uhpab_results/ABC_1')));
    await assertSucceeds(getDoc(doc(as('deputy1'), 'uhpab_results/ABC_1')));
    for (const uid of ['principal1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'uhpab_results/ABC_1'), results(uid)));
    }
  });

  it('an assistant publishes a mark only while Auto-verify is on', async () => {
    const withList = (uid, list) => ({ ...results(uid), units: { anatomy: { mark: 60 } }, publishedUnits: list });
    const publish = (uid, subject) => setDoc(doc(as(uid), 'uhpab_results/ABC_1'),
      { ...stamp(uid), publishedUnits: arrayUnion(subject) }, { merge: true });
    await assertSucceeds(setDoc(doc(as('regasst1'), 'uhpab_results/ABC_1'), withList('regasst1', [])));
    await assertSucceeds(publish('regasst1', 'anatomy'));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar: false });
    });
    await assertFails(publish('regasst1', 'chem'));
    await assertSucceeds(publish('registrar1', 'chem'));
  });

  it('anyone who may write results can take a subject off publishedUnits, as a new draft does', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'),
      { ...results('registrar1'), units: { anatomy: { mark: 60 } }, publishedUnits: ['anatomy', 'chem'] }));
    await assertSucceeds(setDoc(doc(as('regasst1'), 'uhpab_results/ABC_1'),
      { ...stamp('regasst1'), publishedUnits: arrayRemove('anatomy') }, { merge: true }));
    const saved = (await getDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'))).data();
    assert.deepStrictEqual(saved.publishedUnits, ['chem']);
    // Not a list of subjects: refused.
    await assertFails(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'),
      { ...stamp('registrar1'), publishedUnits: 'anatomy' }, { merge: true }));
  });

  it('students, tutors and the bursar cannot read results, or get round the Worker', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_results/ABC_1'), results('registrar1')));
    for (const db of [anon(), as('tutor1'), as('bursar1')]) {
      await assertFails(getDoc(doc(db, 'uhpab_results/ABC_1')));
    }
  });

  it('only the bursar allows viewing', async () => {
    await assertSucceeds(setDoc(doc(as('bursar1'), 'result_clearance/ABC_1'), clearance('bursar1')));
    await assertSucceeds(setDoc(doc(as('bursar1'), 'result_clearance/ABC_1'), clearance('bursar1', false)));
    // A Bursar assistant too, while the senior's Auto-verify is on.
    await assertSucceeds(setDoc(doc(as('bursarasst1'), 'result_clearance/ABC_1'), clearance('bursarasst1')));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { bursar: false });
    });
    await assertFails(setDoc(doc(as('bursarasst1'), 'result_clearance/ABC_1'), clearance('bursarasst1', false)));
    await assertFails(setDoc(doc(as('regasst1'), 'result_clearance/ABC_1'), clearance('regasst1')));
    await assertFails(setDoc(doc(as('askari1'), 'result_clearance/ABC_1'), clearance('askari1')));
    await assertSucceeds(getDocs(collection(as('bursar1'), 'result_clearance')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'result_clearance/ABC_1')));
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), 'result_clearance/ABC_1'), clearance(uid)));
    }
    await assertFails(setDoc(doc(anon(), 'result_clearance/ABC_1'), clearance('x')));
    await assertFails(getDoc(doc(anon(), 'result_clearance/ABC_1')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'result_clearance/ABC_1')));
  });
});
