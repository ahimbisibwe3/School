'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  collection, deleteDoc, doc, getDocs, serverTimestamp, setDoc, updateDoc,
} = require('firebase/firestore');
const { env, as, anon } = require('./_helpers');

describe('calendar_events (dated exams, activities and holidays)', () => {
  const event = (uid, extra = {}) => ({
    kind: 'exam', title: 'Anatomy paper 1', date: '2027-03-01', endDate: '2027-03-01',
    start: 540, audience: 'students', createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const add = (db, data, id = 'e1') => setDoc(doc(db, `calendar_events/${id}`), data);
  const seed = () => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), 'calendar_events/e1'), {
      ...event('registrar1'), createdAt: new Date(),
    }));

  it('the Registrar adds and removes an entry', async () => {
    const db = as('registrar1');
    await assertSucceeds(add(db, event('registrar1')));
    await assertSucceeds(deleteDoc(doc(db, 'calendar_events/e1')));
  });

  it('a holiday and an all-day entry need no time', async () => {
    const db = as('registrar1');
    const { start, ...noTime } = event('registrar1');
    await assertSucceeds(add(db, { ...noTime, kind: 'holiday', title: 'Heroes Day' }, 'h1'));
    await assertSucceeds(add(db, noTime, 'a1'));
  });

  it('refuses bad dates, a time on a holiday, extra fields and another name', async () => {
    const db = as('registrar1');
    await assertFails(add(db, event('registrar1', { date: '1 March' })));
    await assertFails(add(db, event('registrar1', { endDate: '2027-02-28' })));
    await assertFails(add(db, event('registrar1', { start: 1440 })));
    await assertFails(add(db, event('registrar1', { kind: 'holiday' })));
    await assertFails(add(db, event('registrar1', { kind: 'party' })));
    await assertFails(add(db, event('registrar1', { other: true })));
    await assertFails(add(db, event('director1')));
  });

  it('only the Registrar writes, and no one edits', async () => {
    await assertFails(add(as('askari1'), event('askari1')));
    await assertFails(add(anon(), event('registrar1')));
    await seed();
    await assertFails(deleteDoc(doc(as('askari1'), 'calendar_events/e1')));
    await assertFails(updateDoc(doc(as('registrar1'), 'calendar_events/e1'), { title: 'Other' }));
  });

  it('staff read; someone not signed in does not', async () => {
    await seed();
    await assertSucceeds(getDocs(collection(as('askari1'), 'calendar_events')));
    await assertFails(getDocs(collection(anon(), 'calendar_events')));
  });
});
