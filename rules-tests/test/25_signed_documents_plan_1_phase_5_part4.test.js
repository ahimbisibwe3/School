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
  it('the Registrar\'s signature on someone else\'s document carries the Registrar\'s verification mark', async () => {
    const signed = (extra = {}) => ({
      signatures: [sig('registrar1', 'Registrar', 'Academic Registrar')], updatedAt: serverTimestamp(), ...extra,
    });
    await seed({ preparedBy: { ...prep('regasst1'), at: new Date() } });
    await assertFails(updateDoc(ref(as('registrar1')), signed()));
    await assertFails(updateDoc(ref(as('registrar1')), signed({ verifiedBy: mark('regasst1') })));
    await assertFails(updateDoc(ref(as('registrar1')), signed({ verifiedBy: { ...mark('registrar1'), mark: 'approved' } })));
    await assertSucceeds(updateDoc(ref(as('registrar1')), signed({ verifiedBy: mark('registrar1') })));
  });
  it('the Registrar\'s own document, or one kept before stamps, takes no mark', async () => {
    const signed = (extra = {}) => ({
      signatures: [sig('registrar1', 'Registrar', 'Academic Registrar')], updatedAt: serverTimestamp(), ...extra,
    });
    await seed({ preparedBy: { ...prep('registrar1'), at: new Date() } });
    await assertFails(updateDoc(ref(as('registrar1')), signed({ verifiedBy: mark('registrar1') })));
    await assertSucceeds(updateDoc(ref(as('registrar1')), signed()));
    await seed({});
    await assertFails(updateDoc(ref(as('registrar1')), signed({ verifiedBy: mark('registrar1') })));
    await assertSucceeds(updateDoc(ref(as('registrar1')), signed()));
  });
  it('an assistant edits as the new preparer, which clears the signatures and the mark', async () => {
    await seed({ signatures: [reg], preparedBy: { ...prep('registrar1'), at: new Date() }, verifiedBy: { ...mark('registrar1'), at: new Date() } });
    await assertFails(updateDoc(ref(as('regasst1')), edited({}, 'registrar1')));
    await assertFails(updateDoc(ref(as('regasst1')), edited({ verifiedBy: mark('regasst1') }, 'regasst1')));
    await assertFails(updateDoc(ref(as('regasst1')), { content: '{"a":1}', signatures: [], status: 'draft', returnReason: null, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('regasst1')), edited({}, 'regasst1')));
  });
});
