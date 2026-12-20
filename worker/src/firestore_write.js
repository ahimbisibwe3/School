// Single-document Firestore writes with the service account.

import { HttpError } from './common.js';
import { encodeFields } from './firestore_values.js';
import { serviceFirestoreRequest } from './firestore_request.js';

export async function createDocument(env, collectionPath, id, data) {
  const query = new URLSearchParams({ documentId: id });
  const response = await serviceFirestoreRequest(
    env,
    `/${collectionPath}?${query}`,
    { method: 'POST', body: JSON.stringify({ fields: encodeFields(data) }) },
  );
  if (response.status === 409) return false;
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  return true;
}

export async function writeDocument(env, path, data) {
  const response = await serviceFirestoreRequest(env, `/${path}`, {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(data) }),
  });
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
  return response.json();
}

export async function deleteDocument(env, path) {
  const response = await serviceFirestoreRequest(env, `/${path}`, {
    method: 'DELETE',
  });
  if (response.status === 404) return;
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
}

// Changes only the named fields; the rest of the document stays as it is.
export async function mergeDocument(env, path, data) {
  const mask = new URLSearchParams();
  for (const key of Object.keys(data)) mask.append('updateMask.fieldPaths', key);
  const response = await serviceFirestoreRequest(env, `/${path}?${mask}`, {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(data) }),
  });
  if (!response.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
}
