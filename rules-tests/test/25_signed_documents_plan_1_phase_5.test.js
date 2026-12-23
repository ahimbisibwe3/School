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

  it('the registrar sends a signature request; the signer sends a return notice', async () => {
    const notice = (from, to, kind) => ({
      toUid: to, kind, title: 'Document', body: 'Please look.', fromUid: from,
      fromName: 'X', createdAt: serverTimestamp(), readAt: null,
    });
    await assertSucceeds(setDoc(doc(as('registrar1'), 'notices', 'sd1'), notice('registrar1', 'principal1', 'signature_request')));
    await assertFails(setDoc(doc(as('regasst1'), 'notices', 'sd2'), notice('regasst1', 'principal1', 'signature_request')));
    await assertFails(setDoc(doc(as('tutor1'), 'notices', 'sd3'), notice('tutor1', 'principal1', 'signature_request')));
    await assertSucceeds(setDoc(doc(as('principal1'), 'notices', 'sd4'), notice('principal1', 'registrar1', 'document_returned')));
    await assertSucceeds(setDoc(doc(as('deputy1'), 'notices', 'sd5'), notice('deputy1', 'registrar1', 'document_returned')));
    await assertFails(setDoc(doc(as('registrar1'), 'notices', 'sd6'), notice('registrar1', 'principal1', 'document_returned')));
  });
});
