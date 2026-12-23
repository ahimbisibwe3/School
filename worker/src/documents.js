// Firestore reads made as the caller.

import { HttpError, firestoreBase } from './common.js';
import { query, read } from './service_account.js';

// ---------------------------------------------------------------- Firestore

// Flattens Firestore's typed values; only string fields are needed here.
const strings = (doc) =>
  Object.fromEntries(
    Object.entries(doc.fields || {}).map(([k, v]) => [k, v.stringValue]),
  );

export async function getDoc(env, path, token) {
  const found = await getDocument(env, path, token);
  return found ? strings(found) : null;
}

export async function getDocument(env, path, token) {
  const res = await fetch(`${firestoreBase(env)}/${path}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });
  // 403/404 both mean "no such record for this caller".
  if (res.status === 403 || res.status === 404) return null;
  if (!res.ok) throw new HttpError(503, 'Could not check your access. Try again.');
  return res.json();
}

// Content record by path: names the current owner (changes on hand-over).
// Read with the service account, so it keeps working once the rules stop
// public reads of content_items.
export async function findContentRecord(env, key) {
  const rows = await readQuery(env, {
    from: [{ collectionId: 'content_items' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'storagePath' },
        op: 'EQUAL',
        value: { stringValue: key },
      },
    },
    limit: 10,
  });
  if (!rows.length) return null;
  // Every record naming this file must agree, so a second record made to
  // point at someone else's file gives no rights over it.
  const owner = rows[0].uploadedByTutorId;
  return {
    owner: rows.every((r) => r.uploadedByTutorId === owner) ? owner : null,
    held: rows.some((r) => r.heldBySchool === true),
  };
}

// A student by number. Service account read: the rules do not let a caller
// look students up by number.
export async function findStudent(env, admissionNumber) {
  const rows = await readQuery(env, {
    from: [{ collectionId: 'students' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'admissionNumber' },
        op: 'EQUAL',
        value: { stringValue: admissionNumber },
      },
    },
    limit: 1,
  });
  return rows[0] ? plainStrings(rows[0]) : null;
}

// A subject record, read with the service account.
export async function findSubject(env, subjectId) {
  const doc = await readService(env, `subjects/${subjectId}`);
  return doc ? plainStrings(doc) : null;
}

// Only string fields are used by callers; keeps the old shape.
const plainStrings = (doc) =>
  Object.fromEntries(
    Object.entries(doc).map(([k, v]) => [k, typeof v === 'string' ? v : undefined]),
  );

async function readQuery(env, structuredQuery) {
  try {
    return await query(env, '', structuredQuery);
  } catch (e) {
    if (e instanceof HttpError) throw new HttpError(503, 'Could not check your access. Try again.');
    throw e;
  }
}

async function readService(env, path) {
  try {
    return await read(env, path);
  } catch (e) {
    if (e instanceof HttpError) throw new HttpError(503, 'Could not check your access. Try again.');
    throw e;
  }
}
