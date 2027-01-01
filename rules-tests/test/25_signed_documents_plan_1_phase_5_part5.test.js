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
  it('nobody signs, verifies or releases in the Registrar\'s place, whatever Auto-verify says', async () => {
    for (const registrar of [true, false]) {
      await env.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar });
      });
      await seed({ preparedBy: { ...prep('regasst1'), at: new Date() } });
      await assertFails(updateDoc(ref(as('regasst1')), {
        signatures: [sig('regasst1', 'RegAsst', 'Deputy Registrar')],
        verifiedBy: mark('regasst1'), updatedAt: serverTimestamp(),
      }));
      await assertFails(updateDoc(ref(as('regasst1')), { verifiedBy: mark('regasst1'), updatedAt: serverTimestamp() }));
      await seed({ signatures: [reg] });
      await assertFails(updateDoc(ref(as('regasst1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
      await seed({ ...withSigner, signatures: [reg] });
      await assertFails(updateDoc(ref(as('principal1')), { status: 'released', releasedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    }
  });
  it('who reads: registrar side, the chosen signer, and released ones for the principal level', async () => {
    await seed({ ...withSigner }, 'waiting');
    await seed({ status: 'released', signatures: [reg], releasedAt: new Date() }, 'done');
    await seed({}, 'plain');
    await assertSucceeds(getDoc(ref(as('registrar1'), 'waiting')));
    await assertSucceeds(getDoc(ref(as('regasst1'), 'plain')));
    await assertSucceeds(getDoc(ref(as('principal1'), 'waiting')));
    await assertFails(getDoc(ref(as('deputy1'), 'waiting')));
    await assertSucceeds(getDoc(ref(as('deputy1'), 'done')));
    await assertFails(getDoc(ref(as('principal1'), 'plain')));
    for (const uid of ['bursar1', 'tutor1', 'director1', 'registrar2']) {
      await assertFails(getDoc(ref(as(uid), 'done')));
    }
    await assertFails(getDoc(ref(anon(), 'done')));
  });
  it('the registrar lists only the active principal and deputy to pick a signer', async () => {
    const staff = collection(as('registrar1'), 'staff');
    await assertSucceeds(getDocs(query(staff, where('role', 'in', ['principal', 'deputyPrincipal']), where('status', '==', 'active'))));
    await assertFails(getDocs(query(staff, where('role', 'in', ['principal', 'deputyPrincipal']))));
    await assertFails(getDocs(staff));
    await assertFails(getDocs(query(collection(as('bursar1'), 'staff'), where('role', 'in', ['principal', 'deputyPrincipal']), where('status', '==', 'active'))));
  });
});
