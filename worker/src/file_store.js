// Reading, writing and deleting objects in the bucket.

import { HttpError } from './common.js';
import { findContentRecord } from './documents.js';

// 100 MB Cloudflare limit; keep in step with UploadRules.
const MAX_BYTES = 95 * 1024 * 1024;

const CONTENT_TYPES = {
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
  png: 'image/png',
  heic: 'image/heic',
  pdf: 'application/pdf',
  doc: 'application/msword',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  xls: 'application/vnd.ms-excel',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

export function parseKey(pathname) {
  if (!pathname.startsWith('/files/')) return null;
  let parts;
  try {
    parts = pathname.slice('/files/'.length).split('/').map(decodeURIComponent);
  } catch {
    return null;
  }
  const [root, subjectId, folder, name, ...rest] = parts;
  if (
    rest.length || root !== 'subjects' || folder !== 'content' ||
    !/^[A-Za-z0-9_-]{1,128}$/.test(subjectId || '') ||
    !name || name === '.' || name === '..' || name.length > 200 ||
    /[\/\\\u0000-\u001f]/.test(name)
  ) return null;
  return { key: parts.join('/'), subjectId, name };
}

export const json = (status, body) => Response.json(body, { status });

export async function upload(request, env, { key, name }, caller) {
  const ext = name.includes('.') ? name.split('.').pop().toLowerCase() : '';
  if (!Object.hasOwn(CONTENT_TYPES, ext)) {
    throw new HttpError(415, 'This file type is not supported.');
  }
  const length = Number(request.headers.get('Content-Length'));
  if (!request.body || !(length > 0)) throw new HttpError(411, 'The file is empty.');
  if (length > MAX_BYTES) throw new HttpError(413, 'The file is larger than 95 MB.');

  const stored = await env.BUCKET.put(key, request.body, {
    // Never overwrite: only write if nothing is at this key yet.
    onlyIf: new Headers({ 'If-None-Match': '*' }),
    httpMetadata: { contentType: CONTENT_TYPES[ext] },
    customMetadata: { uploadedBy: caller.uid },
  });
  if (!stored) throw new HttpError(409, 'A file with this name already exists.');
  return json(201, { key, size: stored.size });
}

export async function download(env, { key, name }) {
  const object = await env.BUCKET.get(key);
  if (!object) throw new HttpError(404, 'File not found.');
  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set('Content-Length', String(object.size));
  headers.set('Content-Disposition', `attachment; filename*=UTF-8''${encodeURIComponent(name)}`);
  headers.set('Cache-Control', 'private, no-store');
  headers.set('X-Content-Type-Options', 'nosniff');
  return new Response(object.body, { headers });
}

export async function remove(env, { key }, caller) {
  const object = await env.BUCKET.head(key);
  if (object) {
    if (!caller.admin) {
      // Delete by current record owner, never a held file; without a record,
      // the original uploader.
      const record = key.startsWith('subjects/')
        ? await findContentRecord(env, key)
        : null;
      const allowed = record
        ? record.owner === caller.uid && !record.held
        : object.customMetadata?.uploadedBy === caller.uid;
      if (!allowed) throw new HttpError(403, 'You can only delete files you own.');
    }
    await env.BUCKET.delete(key);
  }
  return new Response(null, { status: 204 }); // already gone counts as deleted
}
