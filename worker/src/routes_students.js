// Student account, claim, notice and question routes.

import { HttpError } from './common.js';
import { accountRoute } from './routes_students_account.js';
import { noticeRoute } from './routes_students_notices.js';
import { askRoute } from './routes_students_ask.js';

export function studentRoute(request, env, pathname) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  const account = accountRoute(request, env, pathname, only);
  if (account !== undefined) return account;
  const notice = noticeRoute(request, env, pathname, only);
  if (notice !== undefined) return notice;
  return askRoute(request, env, pathname, only);
}
