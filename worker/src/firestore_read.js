// Firestore document reads with the service account.

import { fields } from './firestore_values.js';
import { firestore } from './firestore_request.js';

export async function read(env, path) {
  const doc = await firestore(env, `/${path}`);
  return doc ? fields(doc) : null;
}

export async function query(env, parent, structuredQuery) {
  const rows = await firestore(env, `${parent}:runQuery`, {
    method: 'POST', body: JSON.stringify({ structuredQuery }),
  });
  return (rows || []).filter((r) => r.document).map((r) => ({
    id: r.document.name.split('/').pop(), ...fields(r.document),
  }));
}
