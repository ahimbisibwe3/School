#!/usr/bin/env node
'use strict';

// One-time backfill for admission_numbers: one document per admission number,
// pointing at the student record that holds it. The app looks students up
// through this index (so the students collection need not be listable by the
// public) and it is the reservation that keeps numbers unique.
//
// Run it BEFORE deploying the new rules and app: once the rules are tighter,
// the app can no longer find a student that is not in the index. Safe to
// repeat: it only creates missing entries and never changes or removes one.
//
// Duplicates are never "fixed" here. If two records carry the same number the
// script lists them and writes nothing for that number: the Registrar has to
// decide which record keeps it (the other needs a new number) first.
//
//   cd functions && npm install      (once, for firebase-admin)
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
//   node tool/backfill_admission_numbers.js --project <id>           # dry run
//   node tool/backfill_admission_numbers.js --project <id> --apply   # writes

const path = require('path');

function arg(name) {
  const i = process.argv.indexOf(name);
  return i === -1 ? null : (process.argv[i + 1] ?? true);
}

// Same key as the app's AdmissionNumber.bioKey and the rules' admissionNumberKey.
const numberKey = (n) => (n.includes('/') ? n.replaceAll('/', '_') : `N_${n}`);

// students: [{id, admissionNumber}], existing: Map(key -> studentId).
// Returns what to create, what is already right, and what needs a person.
function plan(students, existing = new Map()) {
  const byKey = new Map();
  const noNumber = [];
  for (const s of students) {
    const n = typeof s.admissionNumber === 'string' ? s.admissionNumber.trim() : '';
    if (!n) { noNumber.push(s.id); continue; }
    const key = numberKey(n);
    if (!byKey.has(key)) byKey.set(key, []);
    byKey.get(key).push({ id: s.id, admissionNumber: n });
  }
  const create = [];
  const present = [];
  const duplicates = [];
  const conflicts = [];
  for (const [key, list] of byKey) {
    if (list.length > 1) { duplicates.push({ key, ids: list.map((x) => x.id) }); continue; }
    const [only] = list;
    if (!existing.has(key)) create.push({ key, admissionNumber: only.admissionNumber, studentId: only.id });
    else if (existing.get(key) === only.id) present.push(key);
    else conflicts.push({ key, indexed: existing.get(key), record: only.id });
  }
  return { create, present, duplicates, conflicts, noNumber };
}

async function main() {
  const project = arg('--project');
  const apply = process.argv.includes('--apply');
  if (!project || project === true) {
    console.error('Usage: backfill_admission_numbers.js --project <firebase project id> [--apply]');
    process.exit(2);
  }
  const admin = require(path.join(__dirname, '..', 'functions', 'node_modules', 'firebase-admin'));
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();

  const students = (await db.collection('students').get()).docs
    .map((d) => ({ id: d.id, admissionNumber: d.get('admissionNumber') }));
  const existing = new Map((await db.collection('admission_numbers').get()).docs
    .map((d) => [d.id, d.get('studentId')]));
  const result = plan(students, existing);

  for (const d of result.duplicates) console.log(`DUPLICATE ${d.key}: records ${d.ids.join(', ')} (skipped)`);
  for (const c of result.conflicts) console.log(`CONFLICT ${c.key}: index points at ${c.indexed}, record is ${c.record} (skipped)`);
  for (const id of result.noNumber) console.log(`NO NUMBER: student ${id} (skipped)`);

  if (apply) {
    for (const c of result.create) {
      // create() fails if the entry appeared meanwhile, so nothing is overwritten.
      await db.collection('admission_numbers').doc(c.key)
        .create({ admissionNumber: c.admissionNumber, studentId: c.studentId });
    }
  }
  console.log(
    `${apply ? 'Created' : 'Would create'} ${result.create.length} of ${students.length} entries ` +
    `(${result.present.length} already there, ${result.duplicates.length} duplicates, ` +
    `${result.conflicts.length} conflicts, ${result.noNumber.length} without a number).` +
    (apply ? '' : ' Dry run: nothing written. Add --apply to write.'));
  if (result.duplicates.length || result.conflicts.length) process.exitCode = 1;
}

module.exports = { plan, numberKey };
if (require.main === module) {
  main().catch((e) => { console.error(e); process.exit(1); });
}
