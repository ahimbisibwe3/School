'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');
const { as } = require('./_helpers');
const { classPath, classBlock, seed, autoVerifyOff } = require('./_circular_fixtures');

const lines = (n) => Array.from({ length: n }, (_, i) => ({ name: `Line ${i}`, amount: 1000 }));

describe('circulars: a class block', () => {
  it('the senior Bursar adds, edits and deletes a block while the circular is a draft', async () => {
    await seed();
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, classPath), classBlock('bursar1')));
    await assertSucceeds(setDoc(doc(db, classPath), classBlock('bursar1', { total: 1000000, lines: lines(1) })));
    await assertSucceeds(deleteDoc(doc(db, classPath)));
  });

  it('is refused once the circular is published, and when there is no circular', async () => {
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1')));
    await seed('published');
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1')));
    await assertFails(deleteDoc(doc(db, classPath)));
  });

  it('a Bursar assistant edits a draft block while Auto-verify is on', async () => {
    await seed();
    const db = as('bursarasst1');
    await assertSucceeds(setDoc(doc(db, classPath), classBlock('bursarasst1')));
    await assertSucceeds(deleteDoc(doc(db, classPath)));
  });

  it('an assistant is refused while Auto-verify is off', async () => {
    await seed();
    await autoVerifyOff('bursar');
    await assertFails(setDoc(doc(as('bursarasst1'), classPath), classBlock('bursarasst1')));
    await assertFails(deleteDoc(doc(as('bursarasst1'), classPath)));
    await assertSucceeds(setDoc(doc(as('bursar1'), classPath), classBlock('bursar1')));
  });

  it('is refused for the Registrar, the Principal and tutors, and open to the Deputy', async () => {
    await seed();
    for (const uid of ['registrar1', 'principal1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), classPath), classBlock(uid)));
    }
    await assertSucceeds(setDoc(doc(as('deputy1'), classPath), classBlock('deputy1')));
  });

  it('is read by the Bursar side, the Registrar and principal level only', async () => {
    await seed();
    for (const uid of ['bursar1', 'bursarasst1', 'registrar1', 'principal1']) {
      await assertSucceeds(getDoc(doc(as(uid), classPath)));
    }
    await assertFails(getDoc(doc(as('tutor1'), classPath)));
  });

  it('must be named after its class, and use a real track, year and semester', async () => {
    await seed();
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { year: 2 })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { programType: 'diplomaDirectNursing' })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { semester: 3 })));
    await assertFails(setDoc(doc(db, 'circulars/20270105-1432-class-diplomaExtensionNursing-Y1S2/classes/anything'), classBlock('bursar1')));
  });

  it('refuses bad amounts, empty or oversize lists and unknown fields', async () => {
    await seed();
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { total: -1 })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { total: 12.5 })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { lines: [] })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { lines: lines(31) })));
    await assertSucceeds(setDoc(doc(db, classPath), classBlock('bursar1', { lines: lines(30) })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { requirements: lines(41) })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', { extra: 1 })));
    await assertFails(setDoc(doc(db, classPath), classBlock('bursar1', {
      plan: { startMinimum: -5, instalments: [], clearBy: 'x' },
    })));
  });
});
