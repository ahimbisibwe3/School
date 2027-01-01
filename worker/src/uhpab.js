// UHPAB for students, with fee block. POST /uhpab: a signed-in student sends
// no number (it comes from the account's link); a bare number is refused. Files at /files/uhpab/{admissionKey}/{docId}/{name}. Registrar
// uploads and deletes; Registrar and Principal level download; a student
// downloads only their own published documents.

import { HttpError } from './common.js';
import { read, query } from './fees.js';
import { accountStudent } from './student_session.js';

export const READERS = ['principal', 'deputyPrincipal', 'registrar'];

// Same id as AdmissionNumber.bioKey in the app.
export const admissionKey = (admissionNumber) =>
  admissionNumber.includes('/') ? admissionNumber.replaceAll('/', '_') : `N_${admissionNumber}`;

// Open only if all fees paid or Bursar allows; no record = blocked.
export async function isBlocked(env, admissionNumber) {
  if ((await read(env, `result_clearance/${admissionKey(admissionNumber)}`))?.allowed === true) {
    return false;
  }
  const records = await query(env, '', {
    from: [{ collectionId: 'student_fees' }],
    where: { fieldFilter: {
      field: { fieldPath: 'admissionNumber' }, op: 'EQUAL', value: { stringValue: admissionNumber },
    } },
  });
  return !records.length ||
    !records.every((r) => r.tuition > 0 && r.paid >= r.tuition);
}

// Documents carry their own flag. A mark is published only if its subject is
// in `publishedUnits`, which only the Registrar can add to: the flag inside a
// unit can be written by an assistant, so it is ignored.
export const published = (map) =>
  Object.entries(map || {}).filter(([, v]) => v?.published === true);

const publishedMarks = (record) => {
  const ids = new Set(Array.isArray(record?.publishedUnits) ? record.publishedUnits : []);
  return Object.entries(record?.units || {}).filter(([id]) => ids.has(id));
};

// The student behind a Bearer token, for a PIN session that is still live and
// a student who is active now.
export async function activeAccount(env, token, denied) {
  const session = await accountStudent(env, token, denied);
  if (session.student.status !== 'active') throw new HttpError(403, denied);
  return session;
}

export async function uhpabResults(request, env) {
  let body;
  try {
    const text = await request.text();
    if (text.length > 1000) throw new Error('too long');
    body = JSON.parse(text);
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
  const auth = request.headers.get('Authorization') || '';
  if (!auth.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to see your results.');
  // The number comes from the account's link, never from the request.
  const denied = 'You do not have access to these results.';
  const { admissionNumber } = await activeAccount(env, auth.slice(7), denied);
  if (!/^[A-Z0-9][A-Z0-9/.\-]{2,29}$/.test(admissionNumber)) {
    throw new HttpError(403, denied);
  }

  const record = await read(env, `uhpab_results/${admissionKey(admissionNumber)}`);
  const units = publishedMarks(record);
  const documents = published(record?.documents);
  // Nothing about the results is sent while they are blocked.
  const blocked = units.length + documents.length > 0 && (await isBlocked(env, admissionNumber));
  return Response.json({
    blocked,
    units: blocked ? [] : units.map(([subjectId, u]) => ({
      subjectId, subjectName: u.subjectName, year: u.year, semester: u.semester,
      mark: u.mark,
    })),
    documents: blocked ? [] : documents.map(([id, d]) => ({
      id, name: d.name, title: d.title,
    })),
  }, { headers: { 'Cache-Control': 'no-store' } });
}

export { uhpabFile } from './uhpab_files.js';
