// The uploaded circular (a picture or a Word/PDF file the Bursar typed
// elsewhere). Staff use /files/circulars/{semester}/{code}/{name}: the Bursar
// and assistants upload and read, the Principal and Deputy read. A student or
// parent never gets that path; they use POST /circular/file, which finds the
// file from their own issued circular and returns only that one.

import { HttpError } from './common.js';
import { getDocument } from './documents.js';
import { verifyIdTokenClaims } from './token.js';
import { read } from './service_account.js';
import { identify } from './fees_identity.js';
import { upload } from './file_store.js';
import { pickIssued } from './circular_pick.js';

// A circular id: date, time, who it is for and the target (older month ids too).
const SEMESTER = /^(\d{4}-(0[1-9]|1[0-2])|\d{8}-\d{4}-(class|set|student)-[A-Za-z0-9-]{1,48})$/;
const CODE = /^[A-Z0-9]{4,10}$/;

export function parseCircularKey(pathname) {
  if (!pathname.startsWith('/files/circulars/')) return null;
  let parts;
  try {
    parts = pathname.slice('/files/circulars/'.length).split('/').map(decodeURIComponent);
  } catch {
    return null;
  }
  const [semester, code, name, ...rest] = parts;
  if (
    rest.length || !SEMESTER.test(semester || '') || !CODE.test(code || '') ||
    !name || name === '.' || name === '..' || name.length > 200 ||
    /[\/\\\u0000-\u001f]/.test(name)
  ) return null;
  return { key: `circulars/${semester}/${code}/${name}`, name };
}

const roleList = (staff) =>
  (staff.fields?.roles?.arrayValue?.values ?? []).map((v) => v.stringValue);

// Who is asking: the Bursar or an assistant (read and write), or the
// Principal and Deputy (read only).
async function staffCaller(request, env) {
  const auth = request.headers.get('Authorization') || '';
  if (!auth.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to use files.');
  const token = auth.slice(7);
  const { sub: uid } = await verifyIdTokenClaims(token, env.FIREBASE_PROJECT_ID);
  const staff = await getDocument(env, `staff/${uid}`, token);
  const f = staff?.fields;
  const denied = new HttpError(403, 'You do not have access to this file.');
  if (f?.status?.stringValue !== 'active') throw denied;
  const role = f.role?.stringValue;
  const writer = role === 'bursar' || role === 'deputyPrincipal' ||
    (role === 'staffMember' && roleList(staff).includes('bursarAssistant'));
  const reader = writer || ['principal', 'deputyPrincipal'].includes(role);
  if (!reader || (!writer && request.method !== 'GET')) throw denied;
  return { uid };
}

const send = (object, name, disposition) => {
  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set('Content-Length', String(object.size));
  headers.set('Content-Disposition',
    `${disposition}; filename*=UTF-8''${encodeURIComponent(name)}`);
  headers.set('Cache-Control', 'private, no-store');
  headers.set('X-Content-Type-Options', 'nosniff');
  return new Response(object.body, { headers });
};

export async function circularFile(request, env, file) {
  if (!['GET', 'PUT'].includes(request.method)) {
    throw new HttpError(405, 'Method not allowed.');
  }
  const caller = await staffCaller(request, env);
  if (request.method === 'PUT') return upload(request, env, file, caller);
  const object = await env.BUCKET.get(file.key);
  if (!object) throw new HttpError(404, 'File not found.');
  return send(object, file.name, 'attachment');
}

// POST /circular/file: the student's own uploaded circular. Same identity
// check as /circular. `inline: true` lets a browser show it for printing.
export async function studentCircularFile(request, env) {
  const clone = request.clone();
  const inline = (await clone.json().catch(() => ({})))?.inline === true;
  const { code } = await identify(request, env, 'You do not have access to this circular.');
  const issued = (await pickIssued(env, code))?.issued;
  if (issued?.kind !== 'file' || !issued.file?.key) {
    throw new HttpError(404, 'There is no file for your circular.');
  }
  const object = await env.BUCKET.get(issued.file.key);
  if (!object) throw new HttpError(404, 'File not found.');
  return send(object, issued.file.name, inline ? 'inline' : 'attachment');
}
