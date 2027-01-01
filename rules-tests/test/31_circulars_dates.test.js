'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');
const { as } = require('./_helpers');
const { datesPath, dates, seed, stamp } = require('./_circular_fixtures');

describe('circulars: reporting dates', () => {
  it('the Registrar writes the dates, before and after publishing', async () => {
    await seed();
    await assertSucceeds(setDoc(doc(as('registrar1'), datesPath), dates('registrar1')));
    await seed('published');
    await assertSucceeds(setDoc(doc(as('registrar1'), datesPath),
      dates('registrar1', { reportingDate: '2027-01-18' })));
  });

  it('nobody else writes dates, not even the Bursar', async () => {
    await seed();
    for (const uid of ['bursar1', 'bursarasst1', 'principal1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), datesPath), dates(uid)));
    }
  });

  it('the Registrar cannot write fees, requirements or the circular itself', async () => {
    await seed();
    const db = as('registrar1');
    await assertFails(setDoc(doc(db, 'circulars/20270105-1432-class-diplomaExtensionNursing-Y1S2/classes/diplomaExtensionNursing_Y1S2'), {
      programType: 'diplomaExtensionNursing', year: 1, semester: 2, label: 'x',
      lines: [{ name: 'Tuition', amount: 1 }], total: 1,
      plan: { startMinimum: 1, instalments: [], clearBy: 'x' }, requirements: [], ...stamp('registrar1'),
    }));
    await assertFails(setDoc(doc(db, 'circulars/20270105-1432-class-diplomaExtensionNursing-Y1S2'), { title: 'Mine', ...stamp('registrar1') }));
  });

  it('needs a circular, a real class key, a real date and a real time', async () => {
    const db = as('registrar1');
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1')));
    await seed();
    await assertFails(setDoc(doc(db, 'circulars/20270105-1432-class-diplomaExtensionNursing-Y1S2/dates/nonsense'), dates('registrar1')));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { reportingDate: '15 Jan 2027' })));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { reportingTime: '5pm' })));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { reportingTime: '24:00' })));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { sneaky: true })));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { signedName: 7 })));
    await assertFails(setDoc(doc(db, datesPath), dates('registrar1', { signedPosition: 'x'.repeat(101) })));
  });

  it('keeps who signed: a short name and position', async () => {
    await seed();
    await assertSucceeds(setDoc(doc(as('registrar1'), datesPath),
      dates('registrar1', { signedName: 'Rose Namatovu', signedPosition: 'Registrar' })));
  });

  it('is read by the Registrar, Bursar side and principal level; never deleted', async () => {
    await seed();
    await setDoc(doc(as('registrar1'), datesPath), dates('registrar1'));
    for (const uid of ['registrar1', 'bursar1', 'bursarasst1', 'principal1']) {
      await assertSucceeds(getDoc(doc(as(uid), datesPath)));
    }
    await assertFails(getDoc(doc(as('tutor1'), datesPath)));
    await assertFails(deleteDoc(doc(as('registrar1'), datesPath)));
  });
});
