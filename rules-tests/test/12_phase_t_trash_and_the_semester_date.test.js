'use strict';

const path = require('path');
const assert = require('assert');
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
  Timestamp,
} = require('firebase/firestore');
const {
  env,
  subject,
  admitStudent,
  ttBase,
  as,
  student,
} = require('./_helpers');

describe('Phase T: Trash and the semester date', () => {
  const stamp = (uid) => ({ deletedBy: uid, deletedAt: serverTimestamp() });
  const item = (uid, kind, originalPath, snapshot, extra = {}) => ({
    kind, label: 'Item', originalPath, snapshot, ...stamp(uid), ...extra,
  });
  // Moves [path] to Trash in one batch, as the app does.
  const trash = (uid, kind, path, snapshot, { id, extra, keep } = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    const ref = id ? doc(db, `trash/${id}`) : doc(collection(db, 'trash'));
    batch.set(ref, item(uid, kind, path, snapshot, extra));
    if (!keep) batch.delete(doc(db, path));
    return batch.commit();
  };
  const trashedId = 'item1';
  const restore = (uid, path, data, id = trashedId) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, path), data);
    batch.delete(doc(db, `trash/${id}`));
    return batch.commit();
  };

  it('the registrar trashes a subject, assignment and timetable', async () => {
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject));
    await assertSucceeds(trash('registrar1', 'tutor_assignment', 'tutor_assignments/tutor1_s1',
      { tutorId: 'tutor1', subjectId: 's1' }));
    await assertSucceeds(trash('registrar1', 'timetable', 'timetables/tt_draft', { title: 'x' }));
    await env.withSecurityRulesDisabled(async (ctx) => {
      assert.equal((await getDoc(doc(ctx.firestore(), 'subjects/s1'))).exists(), false);
    });
  });

  it('nobody else trashes anything (an assistant may, see the last batch below)', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(trash(uid, 'subject', 'subjects/s1', subject));
    }
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'trash/x'),
      item('registrar1', 'subject', 'subjects/s1', subject)));
  });

  it('an item that leaves the original in place is refused', async () => {
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', subject, { keep: true }));
  });

  it('students and other collections cannot be trashed', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await admitStudent(doc(ctx.firestore(), 'students/st1'), { admissionNumber: 'ABC/1', status: 'active' });
    });
    await assertFails(trash('registrar1', 'student', 'students/st1', { admissionNumber: 'ABC/1' }));
    await assertFails(trash('registrar1', 'subject', 'students/st1', { admissionNumber: 'ABC/1' }));
    await assertFails(trash('registrar1', 'subject', 'staff/registrar1', { name: 'R' }));
    await assertFails(trash('registrar1', 'subject', 'subjects/s1/x/y', subject));
    await assertFails(deleteDoc(doc(as('registrar1'), 'students/st1')));
  });

  it('refuses a false stamp, a wrong path for the kind and extra fields', async () => {
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', subject,
      { extra: { deletedBy: 'principal1' } }));
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', subject,
      { extra: { deletedAt: new Date() } }));
    await assertFails(trash('registrar1', 'timetable', 'subjects/s1', subject));
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', subject,
      { extra: { note: 'extra' } }));
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', 'not a map'));
    await assertFails(trash('registrar1', 'subject', 'subjects/s1', subject,
      { extra: { label: '' } }));
  });

  it('only the registrar reads Trash; nobody edits an item', async () => {
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject, { id: trashedId }));
    await assertSucceeds(getDoc(doc(as('registrar1'), `trash/${trashedId}`)));
    await assertSucceeds(getDocs(collection(as('registrar1'), 'trash')));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'regasst1', 'tutor1']) {
      await assertFails(getDoc(doc(as(uid), `trash/${trashedId}`)));
      await assertFails(getDocs(collection(as(uid), 'trash')));
    }
    await assertFails(updateDoc(doc(as('registrar1'), `trash/${trashedId}`), { label: 'New' }));
  });

  it('restore recreates the original exactly and removes the item', async () => {
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject, { id: trashedId }));
    await assertSucceeds(restore('registrar1', 'subjects/s1', subject));
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      assert.deepEqual((await getDoc(doc(db, 'subjects/s1'))).data(), subject);
      assert.equal((await getDoc(doc(db, `trash/${trashedId}`))).exists(), false);
    });
  });

  it('a timetable restores with fresh stamps', async () => {
    await assertSucceeds(trash('registrar1', 'timetable', 'timetables/tt_draft',
      { title: 'x' }, { id: trashedId }));
    const data = {
      ...ttBase('registrar1'), status: 'draft', createdBy: 'registrar1',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(), updatedBy: 'registrar1',
    };
    await assertFails(restore('principal1', 'timetables/tt_draft', data));
    await assertSucceeds(restore('registrar1', 'timetables/tt_draft', data));
  });

  it('only the registrar empties Trash', async () => {
    await assertSucceeds(trash('registrar1', 'subject', 'subjects/s1', subject, { id: trashedId }));
    for (const uid of ['principal1', 'deputy1', 'regasst1', 'tutor1']) {
      await assertFails(deleteDoc(doc(as(uid), `trash/${trashedId}`)));
    }
    await assertSucceeds(deleteDoc(doc(as('registrar1'), `trash/${trashedId}`)));
  });

  describe('an ignored discipline report', () => {
    const when = Timestamp.fromDate(new Date('2026-12-01T08:00:00Z'));
    const stored = {
      admissionNumber: 'ABC/1', studentName: 'Stu', date: '2026-12-01', offence: 'Late', action: '',
      reportedBy: 'tutor1', reportedByName: 'T', reportedByRole: 'tutor',
      createdAt: when, state: 'pending', outcome: '', decidedBy: null, decidedAt: null,
    };
    const ignored = { ...stored, state: 'ignored', outcome: 'Noted', decidedBy: 'registrar1', decidedAt: when };
    const seed = (data = stored, id = 'r1') => env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `discipline_reports/${id}`), data);
    });
    const moveToTrash = (uid, data, { id = 'discipline_report_r1', path = 'discipline_reports/r1' } = {}) =>
      trash(uid, 'discipline_report', path, data, { id });

    it('goes to Trash in one batch, by the registrar or an assistant', async () => {
      await seed();
      await assertFails(moveToTrash('principal1', ignored));
      await assertFails(moveToTrash('tutor1', ignored));
      await assertSucceeds(moveToTrash('registrar1', ignored));
      await env.withSecurityRulesDisabled(async (ctx) => {
        assert.equal((await getDoc(doc(ctx.firestore(), 'discipline_reports/r1'))).exists(), false);
      });
    });

    it('needs its own item: a fixed id for the report and no stray deletes', async () => {
      await seed();
      await assertFails(moveToTrash('registrar1', ignored, { id: 'other' }));
      await assertFails(deleteDoc(doc(as('registrar1'), 'discipline_reports/r1')));
      await assertFails(deleteDoc(doc(as('tutor1'), 'discipline_reports/r1')));
    });

    it('a verified report is never trashed', async () => {
      await seed({ ...stored, state: 'verified', outcome: 'Noted', decidedBy: 'registrar1', decidedAt: when });
      await assertFails(moveToTrash('registrar1', ignored));
    });

    it('restores to the inbox undecided, and only from its own item', async () => {
      await seed();
      await assertSucceeds(moveToTrash('registrar1', ignored));
      const back = { ...stored };
      await assertFails(restore('tutor1', 'discipline_reports/r1', back, 'discipline_report_r1'));
      await assertFails(restore('registrar1', 'discipline_reports/r1', ignored, 'discipline_report_r1'));
      await assertFails(restore('registrar1', 'discipline_reports/r1',
        { ...back, offence: 'Changed' }, 'discipline_report_r1'));
      await assertFails(restore('registrar1', 'discipline_reports/r2', back, 'discipline_report_r1'));
      await assertSucceeds(restore('registrar1', 'discipline_reports/r1', back, 'discipline_report_r1'));
      await assertSucceeds(getDoc(doc(as('tutor1'), 'discipline_reports/r1')));
    });

    it('cannot be recreated without a Trash item', async () => {
      await assertFails(setDoc(doc(as('registrar1'), 'discipline_reports/r9'), stored));
    });
  });

  describe('the semester end date', () => {
    const set = (uid, data) => setDoc(doc(as(uid), 'settings/semester'), data);
    const edit = (uid, extra = {}) => ({
      endsOn: '2026-12-20', updatedBy: uid, updatedAt: serverTimestamp(), ...extra,
    });

    it('is set only by the registrar side; the Principal and Deputy may read it', async () => {
      await assertSucceeds(set('registrar1', edit('registrar1')));
      await assertSucceeds(getDoc(doc(as('registrar1'), 'settings/semester')));
      await assertSucceeds(set('regasst1', edit('regasst1')));
      await assertSucceeds(getDoc(doc(as('regasst1'), 'settings/semester')));
      for (const uid of ['principal1', 'deputy1']) {
        await assertFails(set(uid, edit(uid)));
        await assertSucceeds(getDoc(doc(as(uid), 'settings/semester')));
      }
      for (const uid of ['bursar1', 'bursarasst1']) {
        await assertFails(set(uid, edit(uid)));
        await assertSucceeds(getDoc(doc(as(uid), 'settings/semester')));
      }
      for (const uid of ['tutor1', 'askari1']) {
        await assertFails(set(uid, edit(uid)));
        await assertFails(getDoc(doc(as(uid), 'settings/semester')));
      }
    });

    it('takes a YYYY-MM-DD date and nothing else from the app', async () => {
      await assertFails(set('registrar1', edit('registrar1', { endsOn: '20 Dec' })));
      await assertFails(set('registrar1', edit('registrar1', { endsOn: 20261220 })));
      await assertFails(set('registrar1', edit('registrar1', { cleanedFor: '2026-12-20' })));
      await assertFails(set('registrar1', edit('registrar1', { reminderFor: '2026-12-20' })));
      await assertFails(set('registrar1', edit('principal1')));
    });

    it('can be changed, but its markers are the Worker\'s alone', async () => {
      await env.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'settings/semester'), {
          endsOn: '2026-12-20', reminderFor: '2026-12-20', updatedBy: 'registrar1', updatedAt: new Date(),
        });
      });
      await assertSucceeds(updateDoc(doc(as('registrar1'), 'settings/semester'),
        { endsOn: '2027-05-30', updatedBy: 'registrar1', updatedAt: serverTimestamp() }));
      await assertFails(updateDoc(doc(as('registrar1'), 'settings/semester'),
        { reminderFor: null, updatedBy: 'registrar1', updatedAt: serverTimestamp() }));
      await assertFails(deleteDoc(doc(as('registrar1'), 'settings/semester')));
    });
  });

  describe('the semester calendar', () => {
    const set = (uid, data) => setDoc(doc(as(uid), 'settings/semester'), data);
    const stamped = (uid, extra) => ({ updatedBy: uid, updatedAt: serverTimestamp(), ...extra });
    const seedWorkerMarks = () => env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/semester'), {
        startsOn: '2026-08-03', endsOn: '2026-12-18', studentsRolledFor: '2026-08-03',
        cleanedFor: '2026-12-18', updatedBy: 'registrar1', updatedAt: new Date(),
      });
    });

    it('is set by the registrar side alone: not the principal', async () => {
      const dates = { startsOn: '2026-08-03', endsOn: '2026-12-18',
        nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28' };
      await assertSucceeds(set('registrar1', stamped('registrar1', dates)));
      await assertSucceeds(set('regasst1', stamped('regasst1', dates)));
      for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
        await assertFails(set(uid, stamped(uid, dates)));
        await assertFails(updateDoc(doc(as(uid), 'settings/semester'),
          stamped(uid, { nextStartsOn: '2027-01-12' })));
      }
    });

    it('takes any one of the four dates, each as YYYY-MM-DD', async () => {
      await assertSucceeds(set('registrar1', stamped('registrar1', { nextStartsOn: '2027-01-11' })));
      await assertSucceeds(updateDoc(doc(as('registrar1'), 'settings/semester'),
        stamped('registrar1', { nextEndsOn: '2027-05-28' })));
      for (const field of ['startsOn', 'endsOn', 'nextStartsOn', 'nextEndsOn']) {
        await assertFails(updateDoc(doc(as('registrar1'), 'settings/semester'),
          stamped('registrar1', { [field]: '11 Jan 2027' })));
        await assertFails(updateDoc(doc(as('registrar1'), 'settings/semester'),
          stamped('registrar1', { [field]: 20270111 })));
      }
    });

    it('never has an end before its start, or a next semester before this one ends', async () => {
      const ok = { startsOn: '2026-08-03', endsOn: '2026-12-18',
        nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28' };
      await assertSucceeds(set('registrar1', stamped('registrar1', ok)));
      for (const bad of [
        { endsOn: '2026-07-30' },          // ends before it starts
        { endsOn: '2026-08-03' },          // ends the day it starts
        { nextEndsOn: '2027-01-05' },      // next ends before it starts
        { nextStartsOn: '2026-12-18' },    // next starts the day this one ends
        { nextStartsOn: '2026-12-01' },    // next starts before this one ends
        { startsOn: '2026-12-19' },        // this one starts after it ends
      ]) {
        await assertFails(updateDoc(doc(as('registrar1'), 'settings/semester'),
          stamped('registrar1', bad)));
      }
    });

    it('is not created empty', async () => {
      await assertFails(set('registrar1', stamped('registrar1', {})));
    });

    it('keeps the Worker\'s markers out of the app\'s hands', async () => {
      await seedWorkerMarks();
      for (const field of ['studentsRolledFor', 'cleanedFor', 'reminderFor']) {
        await assertFails(updateDoc(doc(as('registrar1'), 'settings/semester'),
          stamped('registrar1', { [field]: null })));
      }
      await assertSucceeds(updateDoc(doc(as('registrar1'), 'settings/semester'),
        stamped('registrar1', { nextStartsOn: '2027-01-11' })));
    });

    it('can still be edited after the Worker has cleared a date', async () => {
      await env.withSecurityRulesDisabled(async (ctx) => {
        await setDoc(doc(ctx.firestore(), 'settings/semester'), {
          startsOn: '2027-01-11', endsOn: null, nextStartsOn: null, nextEndsOn: null,
          studentsRolledFor: '2027-01-11', updatedBy: 'registrar1', updatedAt: new Date(),
        });
      });
      await assertSucceeds(updateDoc(doc(as('registrar1'), 'settings/semester'),
        stamped('registrar1', { endsOn: '2027-05-28' })));
    });
  });
});
