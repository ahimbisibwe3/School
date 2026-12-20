#!/usr/bin/env node
'use strict';

// One-time backfill for the move of "which marks the student may see" out of
// uhpab_results.units[*].published and into uhpab_results.publishedUnits
// (a list of subject ids that only the Registrar can add to).
//
// Until a record has publishedUnits, the Worker shows the student no marks
// from it. So run this BEFORE deploying the new rules, Worker and app, and run
// it again right after, to catch anything published in between. It is safe to
// repeat: it only adds ids, and never removes one.
//
// It trusts the old flag, which an assistant could have set. Read the dry-run
// list and check anything odd against the Registrar's Publish results record
// before applying.
//
//   cd functions && npm install      (once, for firebase-admin)
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
//   node tool/backfill_published_units.js --project <id>           # dry run
//   node tool/backfill_published_units.js --project <id> --apply   # writes

const path = require('path');

function arg(name) {
  const i = process.argv.indexOf(name);
  return i === -1 ? null : (process.argv[i + 1] ?? true);
}

// Ids to add for one record: units flagged published and not yet listed.
function missingIds(data) {
  const listed = new Set(Array.isArray(data.publishedUnits) ? data.publishedUnits : []);
  return Object.entries(data.units || {})
    .filter(([id, u]) => u && u.published === true && !listed.has(id))
    .map(([id]) => id);
}

async function main() {
  const project = arg('--project');
  const apply = process.argv.includes('--apply');
  if (!project || project === true) {
    console.error('Usage: backfill_published_units.js --project <firebase project id> [--apply]');
    process.exit(2);
  }
  const admin = require(path.join(__dirname, '..', 'functions', 'node_modules', 'firebase-admin'));
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();

  const snap = await db.collection('uhpab_results').get();
  let records = 0;
  let marks = 0;
  for (const d of snap.docs) {
    const ids = missingIds(d.data());
    if (!ids.length) continue;
    records++;
    marks += ids.length;
    const last = d.get('updatedBy') || 'unknown';
    console.log(`${d.id}: ${ids.join(', ')} (record last written by ${last})`);
    if (apply) {
      await d.ref.update({ publishedUnits: admin.firestore.FieldValue.arrayUnion(...ids) });
    }
  }
  console.log(
    `${apply ? 'Updated' : 'Would update'} ${records} of ${snap.size} records, ${marks} marks.` +
    (apply ? '' : ' Dry run: nothing written. Add --apply to write.'));
}

module.exports = { missingIds };
if (require.main === module) {
  main().catch((e) => { console.error(e); process.exit(1); });
}
