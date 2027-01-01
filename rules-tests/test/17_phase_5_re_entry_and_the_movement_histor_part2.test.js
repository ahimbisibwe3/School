'use strict';
const assert = require('assert');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  writeBatch,
  deleteField,
} = require('firebase/firestore');

const {
  env,
  numberKey,
  admitStudent,
  as,
  student,
} = require('./_helpers');

describe('Phase 5: re-entry and the movement history', () => {
  const r = () => as('registrar1');
  const person = 'pers1';
  const movePath = (id) => `student_movements/${person}/events/${id}`;
  const move = (extra = {}, uid = 'registrar1') => ({
    kind: 'pushback', personId: person, studentName: 'Stu',
    fromNumber: 'ADM-JULY26-CN-009', toNumber: 'ADM-JAN27-CN-004',
    fromSet: 15, toSet: 15.5, toYear: 1, toSemester: 1,
    reason: '3 papers failed or missed in the semester.',
    createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const reentry = (extra = {}) => ({
    personId: person, reentryOf: person, admissionNumber: 'ADM-JAN27-CN-004',
    name: 'Stu', status: 'active', intake: 'JAN27', setNumber: 15.5,
    programType: 'certificateNursing', year: 1, semester: 1, ...extra,
  });
  const OLD_NUMBER = 'ADM-JULY26-CN-009';
  const NEW_NUMBER = 'ADM-JAN27-CN-004';
  const closing = (extra = {}) => ({ status: 'archived', movedTo: NEW_NUMBER, ...extra });
  // A re-entry is one batch: the new record, and the old one closed.
  const reenterBatch = async (db, newId, newDoc, close = closing(), oldId = person, extraWrites = () => {}) => {
    const batch = writeBatch(db);
    batch.set(doc(db, `students/${newId}`), newDoc);
    if (typeof newDoc.admissionNumber === 'string') {
      batch.set(doc(db, `admission_numbers/${numberKey(newDoc.admissionNumber)}`),
        { admissionNumber: newDoc.admissionNumber, studentId: newId });
    }
    // The closed record names the new one, unless a test says otherwise.
    if (close) batch.update(doc(db, `students/${oldId}`), { movedToId: newId, ...close });
    extraWrites(batch, db);
    return batch.commit();
  };
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      // The new intake is closed: a re-entry may still join it.
      await setDoc(doc(db, 'intakes/JAN27'), { label: 'JAN27', admissionOpen: false, uhpabVerified: true, sets: { certificate: 16 } });
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: OLD_NUMBER, name: 'Stu', programType: 'certificateNursing', status: 'pushedBack', intake: 'JULY26', setNumber: 15 });
      await setDoc(doc(db, 'students/other'), { personId: 'other', admissionNumber: 'ADM-JULY26-CN-010', name: 'Other', programType: 'certificateNursing', status: 'active', intake: 'JULY26' });
      await setDoc(doc(db, 'students/legacy'), { admissionNumber: 'ADM-JULY25-CN-001', name: 'Legacy', programType: 'certificateNursing', status: 'onLeave', leaveReason: 'Illness', leaveSemesters: 1, intake: 'JULY25' });
    });
  });
  it('the old record must be closed in the same batch, pointing at the new number', async () => {
    // Created alone, the old record would stay held.
    await assertFails(admitStudent(doc(r(), 'students/n1'), reentry()));
    await assertFails(reenterBatch(r(), 'n1', reentry(), null));
    // Closed to a different number, or to a different status.
    await assertFails(reenterBatch(r(), 'n1', reentry(), closing({ movedTo: 'ADM-JAN27-CN-099' })));
    await assertFails(reenterBatch(r(), 'n1', reentry(), closing({ status: 'suspended' })));
    await assertFails(reenterBatch(r(), 'n1', reentry(), { status: 'archived' }));
    // Closing the old record alone, even by an assistant, is refused.
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), closing()));
    await assertFails(updateDoc(doc(r(), `students/${person}`), { movedTo: 7 }));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });
  it('a held record is re-entered once only', async () => {
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
    await assertFails(reenterBatch(r(), 'n2', reentry({ admissionNumber: 'ADM-JAN27-CN-007' }),
      closing({ movedTo: 'ADM-JAN27-CN-007' })));
  });
  it('the name and programme must match and the number must be new', async () => {
    await assertFails(reenterBatch(r(), 'n1', reentry({ name: 'Someone Else' })));
    await assertFails(reenterBatch(r(), 'n1', reentry({ programType: 'certificateMidwifery' })));
    await assertFails(reenterBatch(r(), 'n1', reentry({ admissionNumber: OLD_NUMBER }), closing({ movedTo: OLD_NUMBER })));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });
  it('a closed record is frozen', async () => {
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
    const old = doc(r(), `students/${person}`);
    await assertFails(updateDoc(old, { status: 'pushedBack' }));
    await assertFails(updateDoc(old, { status: 'active' }));
    await assertFails(updateDoc(old, { movedTo: 'ADM-JAN27-CN-099' }));
    await assertFails(updateDoc(old, { setNumber: 16 }));
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), { setNumber: 16 }));
    await assertFails(updateDoc(doc(as('regasst1'), `students/${person}`), { htin: 'N123456' }));
  });
});
