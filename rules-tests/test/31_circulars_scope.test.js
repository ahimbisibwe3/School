'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc } = require('firebase/firestore');
const { as } = require('./_helpers');
const { parentPath, parent } = require('./_circular_fixtures');

describe('circular for a class, a set or one student', () => {
  const STUDENT_ID = '20270106-0900-student-PN12345';
  const SET_ID = '20270105-1500-set-6';
  const studentDoc = (uid, extra = {}) => parent(uid, {
    semester: STUDENT_ID, scope: 'student', target: 'PN12345', ...extra,
  });

  it('is made for a class, a set or a student, each named in its id', async () => {
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, parentPath), parent('bursar1')));
    await assertSucceeds(setDoc(doc(db, `circulars/${SET_ID}`), parent('bursar1', {
      semester: SET_ID, scope: 'set', target: '6',
    })));
    await assertSucceeds(setDoc(doc(db, `circulars/${STUDENT_ID}`), studentDoc('bursar1')));
  });

  it('refuses an id that does not match its scope, or an old month id', async () => {
    const db = as('bursar1');
    await assertFails(setDoc(doc(db, `circulars/${STUDENT_ID}`), studentDoc('bursar1', { scope: 'set' })));
    await assertFails(setDoc(doc(db, 'circulars/2027-01'), parent('bursar1', { semester: '2027-01' })));
    await assertFails(setDoc(doc(db, `circulars/${SET_ID}`), parent('bursar1', {
      semester: SET_ID, scope: 'everyone', target: '6',
    })));
    await assertFails(setDoc(doc(db, `circulars/${SET_ID}`), parent('bursar1', {
      semester: SET_ID, scope: 'set', target: '',
    })));
  });

  it('a student circular may carry the chosen detail rows and left-out parts', async () => {
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, `circulars/${STUDENT_ID}`), studentDoc('bursar1', {
      bio: { name: true, dateOfBirth: false, setNumber: false }, hide: ['reporting'],
    })));
    await assertFails(setDoc(doc(db, `circulars/${STUDENT_ID}`), studentDoc('bursar1', {
      bio: { passwordHint: true },
    })));
    await assertFails(setDoc(doc(db, `circulars/${STUDENT_ID}`), studentDoc('bursar1', {
      hide: ['before', 'requirements', 'reporting', 'extra'],
    })));
  });
});
