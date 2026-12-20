// File routes: UHPAB, public posts and subject content.

import { authorize } from './access.js';
import { HttpError } from './common.js';
import { getDocument } from './documents.js';
import { publicFile } from './public.js';
import { verifyIdToken } from './token.js';
import { uhpabFile } from './uhpab.js';
import { circularFile, parseCircularKey } from './circular_file.js';
import { parseKey, upload, download, remove } from './file_store.js';

export async function fileRoute(request, env, pathname) {
  if (pathname.startsWith('/files/uhpab/')) {
    return uhpabFile(request, env, pathname,
      { verifyIdToken, getDocument, upload, download, remove });
  }
  if (pathname.startsWith('/files/public/')) {
    return publicFile(request, env, pathname, { verifyIdToken, getDocument, upload, download, remove });
  }
  if (pathname.startsWith('/files/circulars/')) {
    const circular = parseCircularKey(pathname);
    if (!circular) throw new HttpError(404, 'Not found.');
    return circularFile(request, env, circular);
  }
  const file = parseKey(pathname);
  if (!file) throw new HttpError(404, 'Not found.');
  if (!['GET', 'PUT', 'DELETE'].includes(request.method)) {
    throw new HttpError(405, 'Method not allowed.');
  }
  const caller = await authorize(request, env, file.subjectId);
  if (request.method === 'PUT') return upload(request, env, file, caller);
  if (request.method === 'DELETE') return remove(env, file, caller);
  return download(env, file);
}
