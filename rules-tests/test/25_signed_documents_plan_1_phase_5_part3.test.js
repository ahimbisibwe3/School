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
  it('editing clears signatures; a document with a signer goes back to them', async () => {
    await seed({ signatures: [reg] });
    await assertFails(updateDoc(ref(as('registrar1')), { content: '{"a":1}', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref(as('registrar1')), { content: '{"a":1}', signatures: [reg], status: 'draft', returnReason: null, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref(as('registrar1')), edited()));
    await seed({ ...withSigner, status: 'returned', returnReason: 'Fix', signatures: [reg] });
    await assertFails(updateDoc(ref(as('registrar1')), edited()));
    await assertSucceeds(updateDoc(ref(as('registrar1')), edited({ status: 'awaiting_signature' })));
  });
  it('a released document never changes and cannot be deleted', async () => {
    await seed({ status: 'released', signatures: [reg], releasedAt: new Date() });
    await assertFails(updateDoc(ref(as('registrar1')), edited()));
    await assertFails(updateDoc(ref(as('registrar1')), { title: 'Changed', updatedAt: serverTimestamp() }));
    await assertFails(deleteDoc(ref(as('registrar1'))));
  });
  it('an unreleased document can be deleted by the registrar only', async () => {
    await seed({});
    await assertFails(deleteDoc(ref(as('regasst1'))));
    await assertFails(deleteDoc(ref(as('principal1'))));
    await assertSucceeds(deleteDoc(ref(as('registrar1'))));
  });
  it('a signature needs initials and a typed type, and drawn ones are not accepted yet', async () => {
    await seed({});
    const sign = (s) => updateDoc(ref(as('registrar1')), { signatures: [s], updatedAt: serverTimestamp() });
    const good = sig('registrar1', 'Registrar', 'Academic Registrar');
    await assertFails(sign({ uid: good.uid, name: good.name, position: good.position, signedAt: good.signedAt }));
    await assertFails(sign({ ...good, type: 'drawn' }));
    await assertFails(sign({ ...good, type: 'scribble' }));
    await assertFails(sign({ ...good, initials: '' }));
    await assertFails(sign({ ...good, initials: 'ABCDEFG' }));
    await assertSucceeds(sign(good));
  });
  it('every new document carries its preparer\'s own typed stamp', async () => {
    const { preparedBy, ...without } = fresh();
    await assertFails(setDoc(ref(as('registrar1'), 'p1'), without));
    await assertFails(setDoc(ref(as('registrar1'), 'p2'), fresh('registrar1', { preparedBy: prep('regasst1') })));
    await assertFails(setDoc(ref(as('regasst1'), 'p3'), fresh('regasst1', { preparedBy: { ...prep('regasst1'), name: 'Someone Else' } })));
    await assertFails(setDoc(ref(as('regasst1'), 'p4'), fresh('regasst1', { preparedBy: { ...prep('regasst1'), type: 'drawn' } })));
    await assertFails(setDoc(ref(as('regasst1'), 'p5'), fresh('regasst1', { preparedBy: { ...prep('regasst1'), at: new Date(Date.now() - 60000) } })));
    await assertSucceeds(setDoc(ref(as('regasst1'), 'p6'), fresh('regasst1')));
  });
});
