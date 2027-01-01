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
  it('only the Registrar (or an assistant, see below) re-enters a held student, into an existing intake', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1']) {
      await assertFails(reenterBatch(as(uid), 'n1', reentry()));
    }
    await assertFails(reenterBatch(r(), 'n2', reentry({ intake: 'NOPE' })));
    await assertSucceeds(reenterBatch(r(), 'n1', reentry()));
  });
  it('the new record must point at a held record of the same person', async () => {
    // Someone else's record, an active record, a missing record, no link.
    await assertFails(reenterBatch(r(), 'n3', reentry({ reentryOf: 'other' })));
    await assertFails(reenterBatch(r(), 'n4', reentry({ personId: 'other', reentryOf: person })));
    await assertFails(reenterBatch(r(), 'n5', reentry({ reentryOf: 'gone' })));
    await assertFails(reenterBatch(r(), 'n6', reentry({ reentryOf: 7 })));
    // It starts active.
    await assertFails(reenterBatch(r(), 'n7', reentry({ status: 'retake' })));
  });
  it('a record from before person links re-enters too', async () => {
    await assertSucceeds(reenterBatch(r(), 'n8',
      reentry({ personId: 'legacy', reentryOf: 'legacy', name: 'Legacy', admissionNumber: 'ADM-JAN27-CN-005' }),
      closing({ movedTo: 'ADM-JAN27-CN-005' }), 'legacy'));
  });
  it('an ordinary admission to a closed intake is still refused', async () => {
    const admit = { personId: 'n9', admissionNumber: 'ADM-JAN27-CN-006', name: 'New', status: 'active', intake: 'JAN27' };
    await assertFails(admitStudent(doc(r(), 'students/n9'), admit));
  });
});
