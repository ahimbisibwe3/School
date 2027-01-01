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
  deleteField,
} = require('firebase/firestore');

const {
  env,
  subject,
  tutorSelfEnd,
  withPerson,
  admitStudent,
  as,
  anon,
  student,
} = require('./_helpers');

describe('Phase N: notices', () => {
  const newNotice = (from, to, kind, extra = {}) => ({
    toUid: to, kind, title: 'Case outcome', body: 'The case was verified.',
    fromUid: from, fromName: 'Sender', createdAt: serverTimestamp(), readAt: null, ...extra,
  });
  const seed = async (id = 'n1', to = 'tutor1') => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `notices/${id}`), {
        toUid: to, kind: 'discipline_outcome', title: 'T', body: 'B',
        fromUid: 'registrar1', fromName: 'Registrar', createdAt: new Date(), readAt: null,
      });
    });
  };
  it('the recipient can mark read or unread and archive, and change nothing else', async () => {
    await seed();
    const mark = (uid, extra = {}) =>
      updateDoc(doc(as(uid), 'notices/n1'), { readAt: serverTimestamp(), ...extra });
    await assertFails(mark('registrar1'));
    await assertFails(mark('tutor3'));
    await assertFails(mark('tutor1', { body: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { body: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { readAt: new Date(0) }));
    await assertSucceeds(mark('tutor1'));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { readAt: null }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: null }));
    await assertFails(updateDoc(doc(as('tutor1'), 'notices/n1'), { archivedAt: new Date(0) }));
    await assertFails(updateDoc(doc(as('registrar1'), 'notices/n1'), { archivedAt: serverTimestamp() }));
  });
  it('only the recipient can delete a notice', async () => {
    await seed();
    for (const uid of ['tutor3', 'registrar1', 'principal1']) {
      await assertFails(deleteDoc(doc(as(uid), 'notices/n1')));
    }
    await assertSucceeds(deleteDoc(doc(as('tutor1'), 'notices/n1')));
  });
});
