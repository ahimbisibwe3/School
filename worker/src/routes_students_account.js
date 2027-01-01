// Part of routes_students.js: one group of student routes, tried in order.
// Returns undefined when no route of the group matches the path.
import { endSession, studentStatus } from './student_account.js';
import { studentTools } from './route_tools.js';
import { activate } from './activation_activate.js';
import { blockAccount, issueActivation } from './activation.js';
import { resolveLogin, setUsername } from './student_login.js';
import { linkAccount } from './activation_link.js';
import { redeemForm } from './form_link.js';
import { formPage } from './form_page.js';
import { addEmail, ownEmails, removeEmail, syncRegistrarEmail } from './student_email.js';
import { guardianSession } from './guardian_session.js';
import { cancelStudentDeletion, requestStudentDeletion } from './student_deletion.js';

export function accountRoute(request, env, pathname, only) {
  if (pathname === '/student/status') {
    only('GET');
    return studentStatus(request, env, studentTools);
  }
  if (pathname === '/student/activate') {
    only('POST');
    return activate(request, env, studentTools);
  }
  if (pathname === '/student/delete-request') {
    only('POST');
    return requestStudentDeletion(request, env, studentTools);
  }
  if (pathname === '/student/delete-cancel') {
    only('POST');
    return cancelStudentDeletion(request, env, studentTools);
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
}
