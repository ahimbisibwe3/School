import { HttpError } from './common.js';
import { read } from './fees.js';
import { studentLink } from './student_session.js';
import { verifyIdTokenClaims } from './token.js';
import { READERS, activeAccount, isBlocked } from './uhpab.js';

function parse(pathname) {
  let parts;
  try {
    parts = pathname.slice('/files/'.length).split('/').map(decodeURIComponent);
  } catch {
    return null;
  }
  const [, owner, docId, name, ...rest] = parts;
  if (
    rest.length ||
    !/^[A-Za-z0-9._-]{1,128}$/.test(owner || '') || owner === '.' || owner === '..' ||
    !/^[A-Za-z0-9_-]{1,128}$/.test(docId || '') ||
    !name || name === '.' || name === '..' || name.length > 200 ||
    /[\/\\\u0000-\u001f]/.test(name)
  ) return null;
  return { key: parts.join('/'), owner, docId, name };
}

export async function uhpabFile(request, env, pathname, tools) {
  const file = parse(pathname);
  if (!file) throw new HttpError(404, 'Not found.');
  if (!['GET', 'PUT', 'DELETE'].includes(request.method)) {
    throw new HttpError(405, 'Method not allowed.');
  }
  const denied = new HttpError(403, 'You do not have access to this file.');
  const auth = request.headers.get('Authorization') || '';

  if (auth.startsWith('Bearer ')) {
    const token = auth.slice(7);
    const claims = await verifyIdTokenClaims(token, env.FIREBASE_PROJECT_ID);
    const uid = claims.sub;

    // A linked account is a student account: it never reaches the staff read
    // below, which a student's token is not allowed to make.
    if (await studentLink(env, uid)) {
      if (request.method !== 'GET') throw denied;
      const { admissionNumber, admissionKey: key } =
        await activeAccount(env, token, 'You do not have access to this file.');
      return studentDownload(env, tools, file, admissionNumber, key);
    }
    const fields = (await tools.getDocument(env, `staff/${uid}`, token))?.fields;
    const role = fields?.status?.stringValue === 'active' ? fields.role?.stringValue : null;
    // A Registrar assistant is a custom staff member holding that role.
    const assistant = role === 'staffMember' &&
      (fields.roles?.arrayValue?.values ?? []).some((v) => v.stringValue === 'registrarAssistant');
    if (request.method === 'GET') {
      if (!READERS.includes(role) && !assistant) throw denied;
      return tools.download(env, file);
    }
    if (role !== 'registrar') throw denied;
    if (request.method === 'DELETE') return tools.remove(env, file, { uid, admin: true });
    return tools.upload(request, env, file, { uid });
  }

  throw new HttpError(401, 'Sign in to use files.');
}

// A student's own published document, once their fees allow it.
async function studentDownload(env, tools, file, admissionNumber, key) {
  if (key !== file.owner) throw new HttpError(403, 'You do not have access to this file.');
  const record = await read(env, `uhpab_results/${file.owner}`);
  const listed = record?.documents?.[file.docId];
  if (listed?.published !== true || listed.name !== file.name) {
    throw new HttpError(404, 'File not found.');
  }
  if (await isBlocked(env, admissionNumber)) {
    throw new HttpError(403, 'Your results are held until your fees are cleared. See the Bursar.');
  }
  return tools.download(env, file);
}
