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
  it('each kind can be sent only by its owners', async () => {
    const send = (uid, kind, to = 'tutor1') =>
      setDoc(doc(as(uid), `notices/x_${uid}_${kind}`), newNotice(uid, to, kind));
    await assertSucceeds(send('registrar1', 'discipline_outcome'));
    await assertSucceeds(send('registrar1', 'verification_result', 'regasst1'));
    await assertSucceeds(send('bursar1', 'verification_result', 'bursarasst1'));
    await assertSucceeds(send('principal1', 'post_removed'));
    await assertSucceeds(send('deputy1', 'post_removed'));

    await assertFails(send('bursar1', 'discipline_outcome'));
    await assertFails(send('principal1', 'discipline_outcome'));
    await assertFails(send('registrar1', 'post_removed'));
    await assertFails(send('bursar1', 'post_removed'));
    await assertFails(send('regasst1', 'verification_result'));
    await assertFails(send('askari1', 'post_removed'));
    await assertFails(send('tutor1', 'discipline_outcome', 'tutor3'));
    await assertFails(send('registrar2', 'discipline_outcome'));
    // Only the Worker sends these, with the service account.
    await assertFails(send('registrar1', 'trash_reminder'));
    await assertFails(send('registrar1', 'trash_cleaned'));
    await assertFails(send('registrar1', 'direct_message'));
    await assertFails(setDoc(doc(anon(), 'notices/anon1'), newNotice('registrar1', 'tutor1', 'discipline_outcome')));
  });
  it('a notice must be well-formed and truthfully signed', async () => {
    const db = as('registrar1');
    const ok = (extra) => newNotice('registrar1', 'tutor1', 'discipline_outcome', extra);
    await assertSucceeds(setDoc(doc(db, 'notices/w1'), ok({})));
    await assertSucceeds(setDoc(doc(db, 'notices/w_sensitive'), ok({ sensitive: true })));
    await assertSucceeds(setDoc(doc(db, 'notices/w2'), ok({ ref: { type: 'discipline_case', id: 'c1' } })));
    await assertFails(setDoc(doc(db, 'notices/w3'), ok({ fromUid: 'principal1' })));
    await assertFails(setDoc(doc(db, 'notices/w4'), ok({ createdAt: new Date(0) })));
    await assertFails(setDoc(doc(db, 'notices/w5'), ok({ readAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(doc(db, 'notices/w6'), ok({ title: '' })));
    await assertFails(setDoc(doc(db, 'notices/w7'), ok({ title: 'x'.repeat(101) })));
    await assertFails(setDoc(doc(db, 'notices/w8'), ok({ body: 'x'.repeat(1001) })));
    await assertFails(setDoc(doc(db, 'notices/w9'), ok({ extra: 1 })));
    await assertFails(setDoc(doc(db, 'notices/w10'), ok({ toUid: 'registrar1' })));
    await assertFails(setDoc(doc(db, 'notices/w11'), ok({ toUid: '' })));
    await assertFails(setDoc(doc(db, 'notices/w12'), ok({ ref: { type: 'a', id: 'b', more: 1 } })));
    await assertFails(setDoc(doc(db, 'notices/w_sensitive_invalid'), ok({ sensitive: 'yes' })));
  });
  it('only the recipient reads a notice', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(as('tutor1'), 'notices/n1')));
    for (const uid of ['tutor3', 'registrar1', 'principal1', 'bursar1', 'askari1']) {
      await assertFails(getDoc(doc(as(uid), 'notices/n1')));
    }
    await assertFails(getDoc(doc(anon(), 'notices/n1')));
  });
  it('a person lists only their own notices', async () => {
    await seed('n1', 'tutor1');
    await seed('n2', 'tutor3');
    await assertSucceeds(getDocs(query(collection(as('tutor1'), 'notices'), where('toUid', '==', 'tutor1'))));
    await assertFails(getDocs(query(collection(as('tutor1'), 'notices'), where('toUid', '==', 'tutor3'))));
    await assertFails(getDocs(collection(as('tutor1'), 'notices')));
    await assertFails(getDocs(collection(as('registrar1'), 'notices')));
  });
});
