// Multi-document commits and atomic counters.

import { HttpError } from './common.js';
import { encodeFields } from './firestore_values.js';
import { firestore, serviceFirestoreRequest } from './firestore_request.js';

// Deletes up to 500 documents in one request (one Worker subrequest).
export async function deleteDocuments(env, paths) {
  if (paths.length === 0) return;
  const root = `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents`;
  const response = await serviceFirestoreRequest(env, ':commit', {
    method: 'POST',
    body: JSON.stringify({ writes: paths.map((p) => ({ delete: `${root}/${p}` })) }),
  });
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
}

// Changes only the named fields of up to 500 existing documents in one request
// (one Worker subrequest). A document that does not exist fails the commit.
export async function updateDocuments(env, items) {
  if (items.length === 0) return;
  const root = `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents`;
  const response = await serviceFirestoreRequest(env, ':commit', {
    method: 'POST',
    body: JSON.stringify({
      writes: items.map(({ path, data }) => ({
        update: { name: `${root}/${path}`, fields: encodeFields(data) },
        updateMask: { fieldPaths: Object.keys(data) },
        currentDocument: { exists: true },
      })),
    }),
  });
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
}

// Adds `by` to a number field in one atomic step (creating the document if it
// is missing) and returns the new value. Parallel requests cannot both see
// the old value.
export async function incrementCounter(env, path, field = 'failures', by = 1) {
  const name = `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/${path}`;
  const result = await firestore(env, ':commit', {
    method: 'POST',
    body: JSON.stringify({
      writes: [{
        transform: {
          document: name,
          fieldTransforms: [{ fieldPath: field, increment: { integerValue: String(by) } }],
        },
      }],
    }),
  });
  return Number(result.writeResults[0].transformResults[0].integerValue);
}
