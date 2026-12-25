// Student account, claim, notice and question routes.

import { HttpError } from './common.js';
import { endSession, studentStatus, unlink } from './student_account.js';
import { relink } from './student_recovery.js';
import { sendPush } from './fcm.js';
import { askQuestion, questionPhoto } from './questions.js';
import { sendStudentNotice, studentNotices } from './student_notices.js';
import {
  sendStaffNotice, staffNoticeTargets, studentNoticeFile, uploadStaffNoticeFile,
  studentDocuments, staffNoticeFile,
} from './staff_notices.js';
import { studentTools } from './route_tools.js';
import { activate } from './activation_activate.js';
import { blockAccount, issueActivation } from './activation.js';
import { resolveLogin, setUsername } from './student_login.js';
import { linkAccount } from './activation_link.js';
import { redeemForm } from './form_link.js';
import { formPage } from './form_page.js';
import { addEmail, ownEmails, removeEmail, syncRegistrarEmail } from './student_email.js';
import { guardianSession } from './guardian_session.js';
import {
  mySuggestions, sendSuggestion, complainantAct,
  staffReply, setStatus, suggestionRecipients,
} from './suggestions.js';

// Custom-position staff send by scope; the Principal and Directors by group.
async function postNotice(request, env) {
  const body = await request.clone().json().catch(() => ({}));
  const send = body?.scope ? sendStaffNotice : sendStudentNotice;
  return send(request, env, { ...studentTools, sendPush });
}

export function studentRoute(request, env, pathname) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  if (pathname === '/student/status') {
    only('GET');
    return studentStatus(request, env, studentTools);
  }
  if (pathname === '/student/activate') {
    only('POST');
    return activate(request, env, studentTools);
  }
  if (pathname === '/student/emails') {
    only('GET');
    return ownEmails(request, env, studentTools);
  }
  if (pathname === '/student/email/add') {
    only('POST');
    return addEmail(request, env, studentTools);
  }
  if (pathname === '/student/email/remove') {
    only('POST');
    return removeEmail(request, env, studentTools);
  }
  if (pathname === '/student/email/sync') {
    only('POST');
    return syncRegistrarEmail(request, env, studentTools);
  }
  if (pathname === '/f') {
    only('GET');
    return formPage(env);
  }
  if (pathname === '/form/redeem') {
    only('POST');
    return redeemForm(request, env, studentTools);
  }
  if (pathname === '/student/link') {
    only('POST');
    return linkAccount(request, env, studentTools);
  }
  if (pathname === '/student/guardian/session') {
    only('POST');
    return guardianSession(request, env, studentTools);
  }
  if (pathname === '/student/login/resolve') {
    only('POST');
    return resolveLogin(request, env, studentTools);
  }
  if (pathname === '/student/username') {
    only('POST');
    return setUsername(request, env, studentTools);
  }
  if (pathname === '/student/activation/issue') {
    only('POST');
    return issueActivation(request, env, studentTools);
  }
  if (pathname === '/student/activation/block') {
    only('POST');
    return blockAccount(request, env, studentTools);
  }
  if (pathname === '/student/signout') {
    only('POST');
    return endSession(request, env, studentTools);
  }
  if (pathname === '/student/notices/targets') {
    only('GET');
    return staffNoticeTargets(request, env, studentTools);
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
  const sugTools = { ...studentTools, sendPush };
  if (pathname === '/suggestions/recipients') {
    only('GET');
    return suggestionRecipients(request, env, sugTools);
  }
  if (pathname === '/suggestions') {
    if (request.method === 'GET') return mySuggestions(request, env, sugTools);
    only('POST');
    return sendSuggestion(request, env, sugTools);
  }
  const suggestionAct = pathname.match(
    /^\/suggestions\/([A-Za-z0-9_-]{1,128})\/(reply|withdraw|seen|staff-reply|status)$/);
  if (suggestionAct) {
    only('POST');
    const [, id, act] = suggestionAct;
    if (act === 'staff-reply') return staffReply(request, env, sugTools, id);
    if (act === 'status') return setStatus(request, env, sugTools, id);
    return complainantAct(request, env, sugTools, id, act);
  }
  const questionTools = { ...studentTools, sendPush };
  if (pathname === '/questions') {
    only('POST');
    return askQuestion(request, env, questionTools);
  }
  const photoOfQuestion = pathname.match(/^\/questions\/([^/]+)\/photo$/);
  if (photoOfQuestion) {
    only('GET');
    return questionPhoto(request, env, questionTools, photoOfQuestion[1]);
  }
  if (pathname === '/student/relink') {
    only('POST');
    return relink(request, env, studentTools);
  }
}
