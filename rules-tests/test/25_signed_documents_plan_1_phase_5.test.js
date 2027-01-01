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
  it('the registrar creates a draft; others cannot, nor a signed or released start', async () => {
    await assertSucceeds(setDoc(ref(as('registrar1')), fresh()));
    await assertSucceeds(setDoc(ref(as('regasst1'), 'd2'), fresh('regasst1')));
    for (const uid of ['principal1', 'bursar1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(ref(as(uid), 'd3'), fresh(uid)));
    }
    await assertFails(setDoc(ref(as('registrar1'), 'd4'), fresh('registrar1', { status: 'released' })));
    await assertFails(setDoc(ref(as('registrar1'), 'd5'), fresh('registrar1', { signatures: [old('registrar1', 'Registrar', 'R')] })));
    await assertFails(setDoc(ref(as('registrar1'), 'd6'), fresh('registrar1', { signerUid: 'principal1' })));
    await assertFails(setDoc(ref(as('registrar1'), 'd7'), fresh('registrar1', { kind: 'other' })));
  });
  it('the registrar signs once, as themselves, with their own name', async () => {
    await seed({});
    await assertFails(updateDoc(ref(as('registrar1')), { signatures: [sig('registrar1', 'Someone Else', 'Academic Registrar')], updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('registrar1')), { signatures: [sig('principal1', 'Principal', 'Principal')], updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('registrar1')), { signatures: [sig('registrar1', 'Registrar', 'Academic Registrar')], updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('registrar1')), { signatures: [reg, sig('registrar1', 'Registrar', 'Academic Registrar')], updatedAt: serverTimestamp() }));
  });
  it('a signature cannot be back-dated or dated in the future', async () => {
    await seed({});
    const day = 24 * 60 * 60 * 1000;
    const at = (offset) => new Date(Date.now() + offset);
    await assertFails(updateDoc(ref(as('registrar1')), { signatures: [sig('registrar1', 'Registrar', 'Academic Registrar', at(-30 * day))], updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('registrar1')), { signatures: [sig('registrar1', 'Registrar', 'Academic Registrar', at(2 * day))], updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('registrar1')), { signatures: [sig('registrar1', 'Registrar', 'Academic Registrar', at(-60 * 60 * 1000))], updatedAt: serverTimestamp() }));
  });
  it('an assistant, the principal and others cannot sign as the registrar', async () => {
    await seed({});
    await assertFails(updateDoc(ref(as('regasst1')), { signatures: [sig('regasst1', 'RegAsst', 'Deputy Registrar')], updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('principal1')), { signatures: [sig('principal1', 'Principal', 'Principal')], updatedAt: serverTimestamp() }));
  });
  it('registrar alone: sign, then release', async () => {
    await seed({ signatures: [] });
    await assertFails(updateDoc(ref(as('registrar1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    await seed({ signatures: [reg] });
    await assertFails(updateDoc(ref(as('regasst1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('registrar1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  });
});
