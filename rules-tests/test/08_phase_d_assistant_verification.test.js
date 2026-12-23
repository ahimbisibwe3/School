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
  writeBatch,
  query,
  where,
} = require('firebase/firestore');
const {
  env,
  basePost,
  as,
  anon,
} = require('./_helpers');

describe('Phase D: assistant verification', () => {
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };
  const attendance = (uid) =>
    setDoc(doc(as(uid), 'student_attendance/ABC_1'),
      { admissionNumber: 'ABC/1', units: {}, ...stamp(uid) });
  const feeStatus = (uid) =>
    setDoc(doc(as(uid), 'fee_status/N_ADM_001'), { statuses: { Y1S1: 'cleared' }, ...stamp(uid) });

  const proposal = (uid, name, senior, extra = {}) => ({
    senior, type: 'attendance.save', target: 'student_attendance/ABC_1',
    summary: 'Attendance for ABC/1', payload: { percent: 90 },
    requestedBy: uid, requestedByName: name, status: 'pending', reason: '',
    createdAt: serverTimestamp(), decidedBy: null, decidedAt: null, ...extra,
  });
  const propose = (uid = 'regasst1', name = 'RegAsst', senior = 'registrar', id = 'p1', extra = {}) =>
    setDoc(doc(as(uid), `pending_actions/${id}`), proposal(uid, name, senior, extra));
  const decide = (uid, status, reason = '', extra = {}) =>
    updateDoc(doc(as(uid), 'pending_actions/p1'),
      { status, reason, decidedBy: uid, decidedAt: serverTimestamp(), ...extra });

  it('assistants write directly while Auto-verify is on or unset', async () => {
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(feeStatus('bursarasst1'));
    await switches({ registrar: true });
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(feeStatus('bursarasst1'));
  });

  it('switching Registrar Auto-verify off stops only Registrar assistants', async () => {
    await switches({ registrar: false });
    await assertFails(attendance('regasst1'));
    await assertSucceeds(attendance('registrar1'));
    await assertSucceeds(feeStatus('bursarasst1'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'coursework/c1')));
  });

  it('switching Bursar Auto-verify off stops only Bursar assistants', async () => {
    await switches({ bursar: false });
    await assertFails(feeStatus('bursarasst1'));
    await assertSucceeds(feeStatus('bursar1'));
    await assertSucceeds(attendance('regasst1'));
    await assertSucceeds(getDoc(doc(as('bursarasst1'), 'fee_numbers/PN12345')));
  });

  it('each senior changes only their own switch', async () => {
    const set = (uid, data) =>
      setDoc(doc(as(uid), 'settings/autoVerify'), { ...data, ...stamp(uid) }, { merge: true });
    await assertSucceeds(set('registrar1', { registrar: false }));
    await assertSucceeds(set('bursar1', { bursar: false }));
    await assertSucceeds(set('registrar1', { registrar: true }));
    await assertFails(set('registrar1', { bursar: true }));
    await assertFails(set('bursar1', { registrar: false }));
    await assertFails(set('registrar1', { registrar: 'no' }));
    for (const uid of ['regasst1', 'bursarasst1', 'principal1', 'tutor1', 'registrar2']) {
      await assertFails(set(uid, { registrar: false }));
    }
    await assertSucceeds(getDoc(doc(as('regasst1'), 'settings/autoVerify')));
    await assertFails(getDoc(doc(as('tutor1'), 'settings/autoVerify')));
    await assertFails(getDoc(doc(anon(), 'settings/autoVerify')));
  });

  it('a first write cannot set the other senior\'s switch', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'settings/autoVerify'),
      { registrar: false, bursar: false, ...stamp('registrar1') }));
  });

  it('only a matching assistant proposes, truthfully', async () => {
    await assertSucceeds(propose());
    await assertSucceeds(propose('bursarasst1', 'BursarAsst', 'bursar', 'p2'));
    await assertFails(propose('bursarasst1', 'BursarAsst', 'registrar', 'x1'));
    await assertFails(propose('regasst1', 'RegAsst', 'bursar', 'x2'));
    await assertFails(propose('askari1', 'Askari', 'registrar', 'x3'));
    await assertFails(propose('regasst2', 'RegAsstOff', 'registrar', 'x4'));
    await assertFails(propose('regasst1', 'Someone Else', 'registrar', 'x5'));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x6', { requestedBy: 'registrar1' }));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x7', { status: 'approved' }));
    await assertFails(propose('regasst1', 'RegAsst', 'registrar', 'x8', { extra: 1 }));
  });

  it('the senior approves once; nobody else decides', async () => {
    await propose();
    for (const uid of ['regasst1', 'bursar1', 'principal1', 'tutor1']) {
      await assertFails(decide(uid, 'approved'));
    }
    await assertSucceeds(decide('registrar1', 'approved'));
    await assertFails(decide('registrar1', 'rejected', 'Changed my mind'));
    await assertFails(deleteDoc(doc(as('registrar1'), 'pending_actions/p1')));
  });

  it('a rejection needs a reason and the payload cannot change', async () => {
    await propose();
    await assertFails(decide('registrar1', 'rejected'));
    await assertFails(decide('registrar1', 'approved', '', { payload: { percent: 1 } }));
    await assertFails(updateDoc(doc(as('regasst1'), 'pending_actions/p1'), { payload: { percent: 1 } }));
    await assertSucceeds(decide('registrar1', 'rejected', 'Wrong class'));
    await assertSucceeds(getDoc(doc(as('regasst1'), 'pending_actions/p1')));
  });

  it('people list only what concerns them', async () => {
    await propose();
    const all = (uid, ...filters) =>
      getDocs(query(collection(as(uid), 'pending_actions'), ...filters));
    await assertSucceeds(all('registrar1', where('senior', '==', 'registrar')));
    await assertSucceeds(all('regasst1', where('requestedBy', '==', 'regasst1')));
    await assertFails(all('bursar1', where('senior', '==', 'registrar')));
    await assertFails(all('bursarasst1', where('requestedBy', '==', 'regasst1')));
    await assertFails(all('regasst1'));
  });
});

describe('Phase C: Public Space edit, delete, removal and log', () => {
  const old = basePost('tutor1', 'T', 'tutor');
  const versionDoc = (uid, n, extra = {}) => ({
    title: old.title, body: old.body, category: old.category,
    version: n, savedAt: serverTimestamp(), savedBy: uid, ...extra,
  });
  // The owner's edit: save the text being replaced, then update the post.
  const edit = (uid, postId, fields, { n = 1, saved = {}, skipVersion = false } = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    if (!skipVersion) batch.set(doc(db, `public_posts/${postId}/versions/${n}`), versionDoc(uid, n, saved));
    batch.update(doc(db, `public_posts/${postId}`),
      { title: 'New title', version: n + 1, editedAt: serverTimestamp(), ...fields });
    return batch.commit();
  };
  const remove = (uid, postId, extra = {}) => updateDoc(doc(as(uid), `public_posts/${postId}`), {
    status: 'removed', removedBy: uid, removedByName: 'Admin', removedAt: serverTimestamp(), ...extra,
  });
  const hide = (uid, postId) => updateDoc(doc(as(uid), `public_posts/${postId}`),
    { status: 'deleted', deletedAt: serverTimestamp() });

  it('the owner edits a post, and the old text is kept as version 1, then 2', async () => {
    await assertSucceeds(edit('tutor1', 'pub1', {}));
    await assertSucceeds(edit('tutor1', 'pub1', { title: 'Newer title' }, { n: 2, saved: { title: 'New title' } }));
  });

  it('an edit must save the old text in the same batch, and keep the count right', async () => {
    await assertFails(edit('tutor1', 'pub1', {}, { skipVersion: true }));
    await assertFails(edit('tutor1', 'pub1', { version: 5 }));
    await assertFails(edit('tutor1', 'pub1', {}, { saved: { title: 'Not the real old title' } }));
  });

  it('an edit must stay well-formed and change nothing but the text fields', async () => {
    await assertFails(edit('tutor1', 'pub1', { title: 'Hi' }));
    await assertFails(edit('tutor1', 'pub1', { category: 'spam' }));
    await assertFails(edit('tutor1', 'pub1', { category: 'event' }));
    await assertFails(edit('tutor1', 'pub1', { status: 'archived' }));
    await assertFails(edit('tutor1', 'pub1', { authorName: 'Someone else' }));
    await assertFails(edit('tutor1', 'pub1', { attachments: ['a.jpg'] }));
    await assertFails(edit('tutor1', 'pub1', { mediaUrl: 'http://example.com/a.mp4' }));
    await assertSucceeds(edit('tutor1', 'pub1', { mediaUrl: 'https://example.com/a.mp4' }));
  });

  it('only the owner edits; nobody else, not even an admin', async () => {
    for (const uid of ['tutor3', 'principal1', 'deputy1', 'registrar1', 'bursar1', 'askari1']) {
      await assertFails(edit(uid, 'pub1', {}));
    }
  });

  it('the old versions are read by the owner and the log readers only, and never changed', async () => {
    await assertSucceeds(edit('tutor1', 'pub1', {}));
    for (const uid of ['tutor1', 'principal1', 'deputy1', 'registrar1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'public_posts/pub1/versions/1')));
    }
    for (const uid of ['bursar1', 'tutor3', 'askari1']) {
      await assertFails(getDoc(doc(as(uid), 'public_posts/pub1/versions/1')));
    }
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1/versions/1')));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1/versions/1'), { title: 'Rewritten' }));
    await assertFails(deleteDoc(doc(as('tutor1'), 'public_posts/pub1/versions/1')));
    await assertFails(deleteDoc(doc(as('principal1'), 'public_posts/pub1/versions/1')));
  });

  it('the owner deletes a post: it is hidden from the public but stays in the log', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertSucceeds(hide('tutor1', 'pub1'));
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertFails(getDoc(doc(as('tutor3'), 'public_posts/pub1')));
    for (const uid of ['tutor1', 'principal1', 'deputy1', 'registrar1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'public_posts/pub1')));
    }
    await assertFails(edit('tutor1', 'pub1', {}));
  });

  it('only the owner hides their own post', async () => {
    for (const uid of ['tutor3', 'registrar1', 'bursar1', 'askari1']) {
      await assertFails(hide(uid, 'pub1'));
    }
    await assertFails(updateDoc(doc(as('tutor2'), 'public_posts/pub1'), { status: 'deleted', deletedAt: serverTimestamp() }));
  });

  it('the principal or deputy removes any post without the owner\'s approval, and notifies them', async () => {
    const db = as('principal1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'public_posts/pub1'), {
      status: 'removed', removedBy: 'principal1', removedByName: 'Admin',
      removedAt: serverTimestamp(), removedReason: 'Not suitable',
    });
    batch.set(doc(db, 'notices/rm1'), {
      toUid: 'tutor1', kind: 'post_removed', title: 'Your post was removed',
      body: 'An administrator removed your post.', fromUid: 'principal1',
      fromName: 'Admin', createdAt: serverTimestamp(), readAt: null,
      ref: { type: 'public_post', id: 'pub1' },
    });
    await assertSucceeds(batch.commit());
    await assertSucceeds(remove('deputy1', 'pend1'));
    await assertFails(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertSucceeds(getDoc(doc(as('tutor1'), 'public_posts/pub1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'public_posts/pub1')));
  });

  it('nobody else removes a post, a removal cannot be forged or repeated, and it cannot be undone by the owner', async () => {
    for (const uid of ['tutor1', 'tutor3', 'registrar1', 'bursar1', 'askari1', 'regasst1']) {
      await assertFails(remove(uid, 'pub1'));
    }
    await assertFails(remove('principal1', 'pub1', { removedBy: 'deputy1' }));
    await assertFails(remove('principal1', 'pub1', { removedAt: new Date(0) }));
    await assertFails(remove('principal1', 'pub1', { removedReason: 'x'.repeat(301) }));
    await assertSucceeds(remove('principal1', 'pub1'));
    await assertFails(remove('deputy1', 'pub1'));
    await assertFails(hide('tutor1', 'pub1'));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1'), { status: 'archived' }));
  });

  it('the log: the registrar, principal and deputy list every post; others only published ones', async () => {
    for (const uid of ['registrar1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDocs(collection(as(uid), 'public_posts')));
    }
    await assertFails(getDocs(collection(as('bursar1'), 'public_posts')));
    await assertFails(getDocs(collection(as('askari1'), 'public_posts')));
    await assertFails(getDocs(collection(anon(), 'public_posts')));
  });
});
