'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  writeBatch,
  FieldPath,
  arrayUnion,
} = require('firebase/firestore');
const {
  env,
  as,
  student,
} = require('./_helpers');

describe('Phase 4: publishing results', () => {
  const key = 'ADM-JULY26-DNE-024';
  const person = 'pers1';
  const semesterKey = '2026-07-06';
  const sittingPath = (id) => `uhpab_attempts/${person}/sittings/${id}`;
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const entry = (extra = {}, uid = 'registrar1') => ({
    personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'fail', mark: 45, attempt: 1, ...stamp(uid), ...extra,
  });
  const seeded = (extra = {}) => ({
    personId: person, admissionNumber: key, subjectId: 'anatomy', subjectName: 'Anatomy',
    year: 1, semester: 1, sitting: 1, sittingYear: 1, sittingSemester: 1,
    outcome: 'fail', mark: 45, attempt: 1, updatedBy: 'registrar1', updatedAt: new Date(), ...extra,
  });
  const logEntry = (extra = {}, uid = 'registrar1') => ({
    kind: 'pushback', personId: person, admissionNumber: key, studentName: 'Stu',
    semesterKey, reason: '3 papers failed or missed in the semester.',
    createdBy: uid, createdAt: serverTimestamp(), ...extra,
  });
  const publishRecord = (extra = {}, uid = 'registrar1') => ({
    semesterKey, verified: true, headline: '1 pushback, 3 retakes', students: 12,
    pushbacks: 1, terminations: 0, completed: 0, retakeStudents: 0,
    retakePapers: 3, missedPapers: 2, publishedBy: uid, publishedAt: serverTimestamp(), ...extra,
  });
  const switches = async (data) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), data);
    });
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, `students/${person}`), { personId: person, admissionNumber: key, name: 'Stu', status: 'active' });
      await setDoc(doc(db, sittingPath('anatomy_1')), seeded());
      await setDoc(doc(db, sittingPath('physio_1')), seeded({ subjectId: 'physio', subjectName: 'Physiology', outcome: 'pass', mark: 70, published: true }));
    });
  });

  it('only the Registrar side publishes an entry, once, and never takes it back', async () => {
    const publish = (uid, id = 'anatomy_1') =>
      updateDoc(doc(as(uid), sittingPath(id)), { published: true, ...stamp(uid) });
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(publish(uid));
    }
    await assertFails(updateDoc(doc(as('registrar2'), sittingPath('anatomy_1')),
      { published: true, ...stamp('registrar2') }));
    await assertSucceeds(publish('registrar1'));
    // Not twice, and not back.
    await assertFails(publish('registrar1'));
    await assertFails(updateDoc(doc(as('registrar1'), sittingPath('physio_1')),
      { published: false, ...stamp('registrar1') }));
  });

  it('an assistant publishes an entry only while Auto-verify is on', async () => {
    const publish = () => updateDoc(doc(as('regasst1'), sittingPath('anatomy_1')),
      { published: true, ...stamp('regasst1') });
    await switches({ registrar: false });
    await assertFails(publish());
    await switches({ registrar: true });
    await assertSucceeds(publish());
  });

  it('publishing changes nothing else about the entry', async () => {
    const r = as('registrar1');
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, mark: 80, outcome: 'pass', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, attempt: 2, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: 'yes', ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { published: true, updatedBy: 'x', updatedAt: serverTimestamp() }));
  });

  it('a missed paper is created already published, by the Registrar only', async () => {
    const { mark, attempt, ...base } = entry({ subjectId: 'chem', subjectName: 'Chemistry', outcome: 'missed' });
    await assertSucceeds(setDoc(doc(as('registrar1'), sittingPath('chem_1')), { ...base, published: true }));
    await assertFails(setDoc(doc(as('regasst1'), sittingPath('chem_1')),
      { ...base, published: true, updatedBy: 'regasst1' }));
    // An assistant may still create an unpublished entry (Auto-verify on).
    await assertSucceeds(setDoc(doc(as('regasst1'), sittingPath('bio_1')),
      entry({ subjectId: 'bio', subjectName: 'Biology' }, 'regasst1')));
    await assertSucceeds(setDoc(doc(as('regasst1'), sittingPath('zoo_1')),
      entry({ subjectId: 'zoo', subjectName: 'Zoology', published: false }, 'regasst1')));
  });

  it('an entry is never created corrected', async () => {
    await assertFails(setDoc(doc(as('registrar1'), sittingPath('chem_1')),
      entry({ subjectId: 'chem', corrected: true })));
    await assertFails(setDoc(doc(as('registrar1'), sittingPath('chem_1')),
      entry({ subjectId: 'chem', published: 'yes' })));
  });

  it('correcting a published mark must say so, and the flag stays', async () => {
    const r = as('registrar1');
    // Unpublished: as before, with no flag.
    await assertSucceeds(updateDoc(doc(r, sittingPath('anatomy_1')),
      { outcome: 'pass', mark: 55, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { mark: 60, corrected: true, ...stamp('registrar1') }));
    // Published: flagged, or refused.
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, ...stamp('registrar1') }));
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, corrected: false, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 75, corrected: true, ...stamp('registrar1') }));
    // Once flagged it stays flagged.
    await assertFails(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 76, corrected: false, ...stamp('registrar1') }));
    // Leaving the flag alone keeps it; the flag cannot be cleared.
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 76, ...stamp('registrar1') }));
    await assertSucceeds(updateDoc(doc(r, sittingPath('physio_1')),
      { mark: 77, corrected: true, ...stamp('registrar1') }));
    // A correction cannot also publish.
    await assertFails(updateDoc(doc(r, sittingPath('anatomy_1')),
      { mark: 52, published: true, ...stamp('registrar1') }));
  });

  it('an assistant corrects an unpublished mark but must flag a published one', async () => {
    await assertSucceeds(updateDoc(doc(as('regasst1'), sittingPath('anatomy_1')),
      { mark: 48, ...stamp('regasst1') }));
    await assertFails(updateDoc(doc(as('regasst1'), sittingPath('physio_1')),
      { mark: 71, ...stamp('regasst1') }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), sittingPath('physio_1')),
      { mark: 71, corrected: true, ...stamp('regasst1') }));
  });

  it('the Registrar side writes the log; nobody edits or deletes it', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'lifecycle_log/l1'), logEntry()));
    for (const kind of ['missed', 'pushback', 'termination', 'completed', 'retake']) {
      await assertSucceeds(setDoc(doc(as('registrar1'), `lifecycle_log/k-${kind}`), logEntry({ kind })));
    }
    await assertSucceeds(setDoc(doc(as('regasst1'), 'lifecycle_log/a1'), logEntry({}, 'regasst1')));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1', 'registrar2']) {
      await assertFails(setDoc(doc(as(uid), 'lifecycle_log/l2'), logEntry({}, uid)));
    }
    await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), 'lifecycle_log/l2'), logEntry()));
    await assertFails(updateDoc(doc(as('registrar1'), 'lifecycle_log/l1'), { reason: 'changed' }));
    await assertFails(deleteDoc(doc(as('registrar1'), 'lifecycle_log/l1')));
  });

  it('a log entry is well formed and signed by its writer', async () => {
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ kind: 'expelled' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ reason: '' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ reason: 'x'.repeat(501) })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ semesterKey: 'July' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ admissionNumber: 'ab' })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ extra: 1 })));
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ createdBy: 'someoneelse' })));
    // A client clock is never the server time. A minute in the past cannot
    // equal request.time by chance, which `new Date()` could when the emulator
    // handled the write in the same millisecond.
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), logEntry({ createdAt: new Date(Date.now() - 60000) })));
    const { reason, ...noReason } = logEntry();
    await assertFails(setDoc(doc(r, 'lifecycle_log/l3'), noReason));
  });

  it('the Registrar, assistants and Principal read the log; others do not', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'lifecycle_log/l1'), { kind: 'pushback', semesterKey });
    });
    for (const uid of ['registrar1', 'regasst1', 'principal1', 'deputy1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'lifecycle_log/l1')));
    }
    for (const uid of ['bursar1', 'askari1', 'tutor1', 'regasst2']) {
      await assertFails(getDoc(doc(as(uid), 'lifecycle_log/l1')));
    }
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'lifecycle_log/l1')));
  });

  it('the Registrar side records a publish, once, with the marks verified', async () => {
    await assertSucceeds(setDoc(doc(as('registrar1'), 'uhpab_publishes/p1'), publishRecord()));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(setDoc(doc(as(uid), 'uhpab_publishes/p2'), publishRecord({}, uid)));
    }
    const r = as('registrar1');
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ verified: false })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ semesterKey: 'July' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ pushbacks: -1 })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ students: '12' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ headline: '' })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ publishedBy: 'x' })));
    // A client clock is never the server time. A minute in the past cannot
    // equal request.time by chance, which `new Date()` could when the emulator
    // handled the write in the same millisecond.
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ publishedAt: new Date(Date.now() - 60000) })));
    await assertFails(setDoc(doc(r, 'uhpab_publishes/p2'), publishRecord({ extra: 1 })));
    await assertFails(updateDoc(doc(r, 'uhpab_publishes/p1'), { students: 99 }));
    await assertFails(deleteDoc(doc(r, 'uhpab_publishes/p1')));
    for (const uid of ['registrar1', 'regasst1', 'principal1']) {
      await assertSucceeds(getDoc(doc(as(uid), 'uhpab_publishes/p1')));
    }
    await assertFails(getDoc(doc(as('tutor1'), 'uhpab_publishes/p1')));
  });

  it('one student is published and changed in a single batch', async () => {
    const r = as('registrar1');
    const batch = writeBatch(r);
    // The missed paper, the published entry, the draft mark made visible, the
    // status change and its log.
    const { mark, attempt, ...missed } = entry({ subjectId: 'chem', subjectName: 'Chemistry', outcome: 'missed' });
    batch.set(doc(r, sittingPath('chem_1')), { ...missed, published: true });
    batch.update(doc(r, sittingPath('anatomy_1')), { published: true, ...stamp('registrar1') });
    batch.set(doc(r, `uhpab_results/${key}`), {
      admissionNumber: key,
      units: { anatomy: { published: true } },
      publishedUnits: arrayUnion('anatomy'),
      ...stamp('registrar1'),
    }, { mergeFields: ['admissionNumber', new FieldPath('units', 'anatomy', 'published'), 'publishedUnits', 'updatedBy', 'updatedAt'] });
    batch.update(doc(r, `students/${person}`), { status: 'pushedBack' });
    batch.set(doc(r, 'lifecycle_log/b1'), logEntry());
    batch.set(doc(r, 'lifecycle_log/b2'), logEntry({ kind: 'missed', reason: 'Chemistry has no result.' }));
    await assertSucceeds(batch.commit());
  });

  it('an assistant does the status change and its log only while Auto-verify is on', async () => {
    const a = as('regasst1');
    const change = () => {
      const batch = writeBatch(a);
      batch.update(doc(a, `students/${person}`), { status: 'pushedBack' });
      batch.set(doc(a, 'lifecycle_log/b1'), logEntry({}, 'regasst1'));
      return batch.commit();
    };
    await switches({ registrar: false });
    await assertFails(change());
    await switches({ registrar: true });
    // A status change on its own is allowed (see Phase 5, batch 4), but not
    // with anything else changed beside it.
    await assertFails(updateDoc(doc(a, `students/${person}`), { status: 'suspended', name: 'Other' }));
    await assertSucceeds(change());
  });
});
