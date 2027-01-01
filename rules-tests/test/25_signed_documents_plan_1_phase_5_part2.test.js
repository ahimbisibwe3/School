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
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  as,
  anon,
} = require('./_helpers');

describe('signed documents (Plan 1, phase 5)', () => {
  const ref = (db, id = 'd1') => doc(db, 'signed_documents', id);
  const names = { registrar1: 'Registrar', regasst1: 'RegAsst', principal1: 'Principal', deputy1: 'Deputy' };
  // The caller's own stamp: a preparer's typed signature, or a boss's mark.
  const stampOf = (uid, extra = {}) => ({
    uid, name: names[uid] ?? 'Someone', position: 'Staff', initials: 'AB', at: serverTimestamp(), ...extra,
  });
  const prep = (uid = 'registrar1') => stampOf(uid, { type: 'typed' });
  const mark = (uid = 'registrar1') => stampOf(uid, { mark: 'verified' });
  const fresh = (uid = 'registrar1', extra = {}) => ({
    kind: 'result_slip', admissionNumber: 'X', studentName: 'Student', title: 'Slip',
    content: '{}', status: 'draft', createdBy: uid, createdByName: names[uid] ?? 'Someone',
    signerUid: null, signerName: null, signatures: [], preparedBy: prep(uid), returnReason: null,
    releasedAt: null, createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...extra,
  });
  const sig = (uid, name, position, signedAt = new Date()) => ({ uid, name, position, initials: 'AB', type: 'typed', signedAt });
  // New wording, as the app writes it: signatures and the mark cleared, the editor stamped.
  const edited = (extra = {}, uid = 'registrar1') => ({
    content: '{"a":1}', signatures: [], status: 'draft', returnReason: null,
    preparedBy: prep(uid), verifiedBy: null, updatedAt: serverTimestamp(), ...extra,
  });
  const old = (uid, name, position) => ({ uid, name, position, signedAt: new Date() });
  const seed = async (data, id = 'd1') => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'signed_documents', id), {
        kind: 'result_slip', admissionNumber: 'X', studentName: 'Student', title: 'Slip',
        content: '{}', status: 'draft', createdBy: 'registrar1', createdByName: 'Registrar',
        signerUid: null, signerName: null, signatures: [], returnReason: null,
        releasedAt: null, createdAt: new Date(), updatedAt: new Date(), ...data,
      });
    });
  };
  const withSigner = { signerUid: 'principal1', signerName: 'Principal', status: 'awaiting_signature' };
  const reg = old('registrar1', 'Registrar', 'Academic Registrar');
  const pri = old('principal1', 'Principal', 'Principal');
  it('with a signer, no release until the signer has signed', async () => {
    await seed({ ...withSigner, signatures: [reg] });
    await assertFails(updateDoc(ref(as('registrar1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    await seed({ ...withSigner, signatures: [reg, pri] });
    await assertSucceeds(updateDoc(ref(as('registrar1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  });
  it('the registrar adds the principal or the deputy, nobody else', async () => {
    await seed({});
    const set = (uid, name) => ({ signerUid: uid, signerName: name, status: 'awaiting_signature', returnReason: null, updatedAt: serverTimestamp() });
    await assertSucceeds(updateDoc(ref(as('registrar1')), set('principal1', 'Principal')));
    await assertSucceeds(updateDoc(ref(as('registrar1')), set('deputy1', 'Deputy')));
    await assertFails(updateDoc(ref(as('registrar1')), set('bursar1', 'Bursar')));
    await assertFails(updateDoc(ref(as('registrar1')), set('deputy2', 'Terminated')));
    await assertFails(updateDoc(ref(as('registrar1')), set('director1', 'Director1')));
    await assertFails(updateDoc(ref(as('registrar1')), set('principal1', 'Wrong Name')));
    await assertFails(updateDoc(ref(as('regasst1')), set('principal1', 'Principal')));
  });
  it('the signer can be changed or removed until they sign', async () => {
    await seed({ ...withSigner, signatures: [reg] });
    await assertSucceeds(updateDoc(ref(as('registrar1')), { signerUid: 'deputy1', signerName: 'Deputy', status: 'awaiting_signature', returnReason: null, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('registrar1')), { signerUid: null, signerName: null, status: 'draft', returnReason: null, updatedAt: serverTimestamp() }));
    await seed({ ...withSigner, signatures: [reg, pri] });
    await assertFails(updateDoc(ref(as('registrar1')), { signerUid: null, signerName: null, status: 'draft', returnReason: null, updatedAt: serverTimestamp() }));
  });
  it('only the chosen signer signs, with their own name', async () => {
    await seed({ ...withSigner });
    await assertFails(updateDoc(ref(as('deputy1')), { signatures: [sig('deputy1', 'Deputy', 'Deputy Principal')], updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('principal1')), { signatures: [sig('principal1', 'Registrar', 'Principal')], updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('principal1')), { signatures: [sig('principal1', 'Principal', 'Principal')], updatedAt: serverTimestamp() }));
  });
  it('the signer cannot sign a draft, a returned or a released document', async () => {
    for (const status of ['draft', 'returned', 'released']) {
      await seed({ ...withSigner, status });
      await assertFails(updateDoc(ref(as('principal1')), { signatures: [sig('principal1', 'Principal', 'Principal')], updatedAt: serverTimestamp() }));
    }
  });
  it('the signer returns it with a reason, and cannot return without one', async () => {
    await seed({ ...withSigner });
    await assertFails(updateDoc(ref(as('principal1')), { status: 'returned', returnReason: '', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('deputy1')), { status: 'returned', returnReason: 'No', updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('principal1')), { status: 'returned', returnReason: 'Wrong grade', updatedAt: serverTimestamp() }));
  });
});
