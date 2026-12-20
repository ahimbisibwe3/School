// Staff decisions on an application, and the applications list.

import { HttpError } from './common.js';
import { decidePayment } from './admissions_payment.js';
import { markAdmitted } from './admissions_admit.js';
import { decide, recordInterview } from './admissions_decision.js';
import { start } from './admissions_start.js';
import { submitted } from './admissions_status.js';

export function staffRoute(request, env, pathname, tools) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  const interview = pathname.match(/^\/admissions\/applications\/([a-f0-9]{32})\/interview$/);
  if (interview) {
    only('POST');
    return recordInterview(request, env, tools, interview[1]);
  }
  const admitted = pathname.match(/^\/admissions\/applications\/([a-f0-9]{32})\/admitted$/);
  if (admitted) {
    only('POST');
    return markAdmitted(request, env, tools, admitted[1]);
  }
  const decision = pathname.match(/^\/admissions\/applications\/([a-f0-9]{32})\/payment$/);
  if (decision) {
    only('POST');
    return decidePayment(request, env, tools, decision[1]);
  }
  const stage = pathname.match(/^\/admissions\/applications\/([a-f0-9]{32})\/decision$/);
  if (stage) {
    only('POST');
    return decide(request, env, tools, stage[1]);
  }
  if (pathname === '/admissions/applications') {
    if (request.method === 'GET') return submitted(request, env, tools);
    only('POST');
    return start(request, env, tools);
  }
}
