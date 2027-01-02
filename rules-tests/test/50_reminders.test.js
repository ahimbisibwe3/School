'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  collection, deleteDoc, doc, getDocs, query, serverTimestamp, setDoc, updateDoc, where,
} = require('firebase/firestore');
const { env, as } = require('./_helpers');

describe('reminders', () => {
  const reminder = (uid, extra = {}) => ({
    uid, text: 'Mark the register', createdAt: serverTimestamp(),
    remindAt: null, notifyAt: null, ...extra,
  });
  const add = (db, data) => setDoc(doc(db, 'reminders/r1'), data);

  it('a person adds, reads and finishes their own', async () => {
    const db = as('askari1');
    await assertSucceeds(add(db, reminder('askari1')));
    await assertSucceeds(getDocs(query(collection(db, 'reminders'), where('uid', '==', 'askari1'))));
    await assertSucceeds(deleteDoc(doc(db, 'reminders/r1')));
  });

  it('nobody else reads, finishes or changes it, and it cannot be edited', async () => {
    await assertSucceeds(add(as('askari1'), reminder('askari1')));
    const other = as('director1');
    await assertFails(getDocs(query(collection(other, 'reminders'), where('uid', '==', 'askari1'))));
    await assertFails(deleteDoc(doc(other, 'reminders/r1')));
    await assertFails(updateDoc(doc(as('askari1'), 'reminders/r1'), { text: 'x' }));
  });

  it('refuses another name, long text, extra fields and a guardian', async () => {
    const db = as('askari1');
    await assertFails(add(db, reminder('director1')));
    await assertFails(add(db, reminder('askari1', { text: 'x'.repeat(201) })));
    await assertFails(add(db, reminder('askari1', { other: true })));
    await assertFails(add(db, reminder('askari1', { notifyAt: new Date() })));
    const guardian = env.authenticatedContext('g1', { guardianOf: 'k1' }).firestore();
    await assertFails(add(guardian, reminder('g1')));
  });
});
