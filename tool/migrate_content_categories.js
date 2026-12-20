#!/usr/bin/env node
'use strict';

// One-time migration for the move of file categories from the Registrar's
// content_types list to a free-text `category` on each content item.
//
// Files uploaded before the change only have contentTypeId. Until they have a
// category the app shows them as "Uncategorised". This copies each type's name
// onto its files. It is safe to repeat: it only fills in files that have no
// category yet, and never touches the content_types collection (delete that
// from the Firebase console afterwards if you wish; nothing reads it now).
//
//   cd functions && npm install      (once, for firebase-admin)
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
//   node tool/migrate_content_categories.js --project <id>           # dry run
//   node tool/migrate_content_categories.js --project <id> --apply   # writes

const path = require('path');

function arg(name) {
  const i = process.argv.indexOf(name);
  return i === -1 ? null : (process.argv[i + 1] ?? true);
}

// The category to write for one item, or null when it needs none.
function categoryFor(data, namesById) {
  if (typeof data.category === 'string' && data.category.trim()) return null;
  const name = namesById.get(data.contentTypeId);
  return typeof name === 'string' && name.trim() ? name.trim() : null;
}

async function main() {
  const project = arg('--project');
  const apply = process.argv.includes('--apply');
  if (!project || project === true) {
    console.error('Usage: migrate_content_categories.js --project <firebase project id> [--apply]');
    process.exit(2);
  }
  const admin = require(path.join(__dirname, '..', 'functions', 'node_modules', 'firebase-admin'));
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();

  const types = await db.collection('content_types').get();
  const namesById = new Map(types.docs.map((d) => [d.id, d.get('name')]));

  const items = await db.collection('content_items').get();
  let updated = 0;
  let orphaned = 0;
  let writer = db.batch();
  let pending = 0;
  for (const d of items.docs) {
    const category = categoryFor(d.data(), namesById);
    if (category === null) {
      if (!(typeof d.get('category') === 'string' && d.get('category').trim())) {
        orphaned++;
        console.log(`${d.id}: no category and its type ${d.get('contentTypeId')} is gone; stays Uncategorised`);
      }
      continue;
    }
    updated++;
    console.log(`${d.id}: ${category}`);
    if (apply) {
      writer.update(d.ref, { category });
      if (++pending === 400) { await writer.commit(); writer = db.batch(); pending = 0; }
    }
  }
  if (apply && pending) await writer.commit();
  console.log(
    `${apply ? 'Updated' : 'Would update'} ${updated} of ${items.size} files; ${orphaned} left Uncategorised.` +
    (apply ? '' : ' Dry run: nothing written. Add --apply to write.'));
}

module.exports = { categoryFor };
if (require.main === module) {
  main().catch((e) => { console.error(e); process.exit(1); });
}
