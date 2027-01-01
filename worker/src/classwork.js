// Classwork: a tutor's own marked-on-paper work for one class. Everything goes
// through here with the service account; the rules deny apps the collection.

import { HttpError } from './common.js';
import { mine, publicList } from './classwork_read.js';
import { subjectWork } from './classwork_common.js';
import { change } from './classwork_write.js';
export { MIN_PUBLIC, performance } from './classwork_common.js';

export function classworkRoute(request, env, pathname, tools) {
  if (pathname !== '/classwork' && !pathname.startsWith('/classwork/')) return undefined;
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  if (pathname === '/classwork') {
    only('POST');
    return change(request, env, tools);
  }
  only('GET');
  if (pathname === '/classwork/mine') return mine(request, env, tools);
  if (pathname === '/classwork/public') return publicList(env, tools);
  const subject = pathname.match(/^\/classwork\/subject\/([A-Za-z0-9_-]{1,128})$/);
  if (subject) return subjectWork(request, env, tools, subject[1]);
  throw new HttpError(404, 'Not found.');
}
