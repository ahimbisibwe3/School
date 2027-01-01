// Part of routes_students.js: one group of student routes, tried in order.
// Returns undefined when no route of the group matches the path.
import { unlink } from './student_account.js';
import { sendPush } from './fcm.js';
import { sendStudentNotice, studentNotices } from './student_notices.js';
import {
  sendStaffNotice, sendOneStudentNotice, staffNoticeTargets, staffNoticeNames, studentNoticeFile, uploadStaffNoticeFile,
  studentDocuments, staffNoticeFile,
} from './staff_notices.js';
import { disciplineStudent } from './discipline_lookup.js';
import { studentTools } from './route_tools.js';

// Custom-position staff send by scope; the Principal and Directors by group.
async function postNotice(request, env) {
  const body = await request.clone().json().catch(() => ({}));
  const send = body?.scope ? sendStaffNotice : sendStudentNotice;
  return send(request, env, { ...studentTools, sendPush });
}

export function noticeRoute(request, env, pathname, only) {
  if (pathname === '/student/notices/targets') {
    only('GET');
    return staffNoticeTargets(request, env, studentTools);
  }
  if (pathname === '/discipline/student') {
    only('POST');
    return disciplineStudent(request, env, studentTools);
  }
  if (pathname === '/student/notices/names') {
    only('POST');
    return staffNoticeNames(request, env, studentTools);
  }
  const noticeUpload = pathname.match(/^\/student\/notices\/file\/([^/]+)\/([^/]+)$/);
  if (noticeUpload) {
    only('PUT');
    return uploadStaffNoticeFile(request, env, studentTools,
      decodeURIComponent(noticeUpload[1]), decodeURIComponent(noticeUpload[2]));
  }
  const docsOf = pathname.match(/^\/student\/documents\/([A-Za-z0-9_-]{1,128})$/);
  if (docsOf) {
    only('GET');
    return studentDocuments(request, env, studentTools, docsOf[1]);
  }
  const sentFile = pathname.match(/^\/student\/documents\/file\/([A-Za-z0-9_-]{16,80})$/);
  if (sentFile) {
    only('GET');
    return staffNoticeFile(request, env, studentTools, sentFile[1]);
  }
  const noticeFile = pathname.match(/^\/student\/notices\/([A-Za-z0-9_-]{16,80})\/file$/);
  if (noticeFile) {
    only('GET');
    return studentNoticeFile(request, env, studentTools, noticeFile[1]);
  }
  if (pathname === '/student/notices/one-student') {
    only('POST');
    return sendOneStudentNotice(request, env, { ...studentTools, sendPush });
  }
  if (pathname === '/student/notices') {
    if (request.method === 'GET') {
      return studentNotices(request, env, studentTools);
    }
    only('POST');
    return postNotice(request, env);
  }
  if (pathname === '/student/unlink') {
    only('POST');
    return unlink(request, env, studentTools);
  }
}
