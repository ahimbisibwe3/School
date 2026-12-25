import { HttpError } from './common.js';
import { ID_PATTERN, SENIORS, activeStaff, deliver, jsonBody, stamp } from './approval_events_delivery.js';

/**
 * Announces an approval request, its decision, or a staff application.
 * The Worker reads the record itself, so only real events are announced.
 */
export async function approvalEvent(request, env, tools) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) {
    throw new HttpError(401, 'Sign in to use notifications.');
  }
  const uid = await tools.verifyIdToken(header.slice(7), env.FIREBASE_PROJECT_ID);
  const { event, id } = (await jsonBody(request)) ?? {};
  if (typeof id !== 'string' || !ID_PATTERN.test(id)) {
    throw new HttpError(400, 'Unknown event.');
  }
  const nothing = () => new HttpError(409, 'That has not happened, so nobody was told.');
  let notified = 0;
  let pushSent = 0;
  const tell = async (noticeId, notice) => {
    pushSent += await deliver(env, tools, noticeId, notice);
    notified++;
  };

  if (event === 'application') {
    const application = await tools.read(env, `staff_applications/${id}`);
    if (id !== uid || application?.status !== 'pending' || !application.verified) {
      throw nothing();
    }
    const name = application.name || 'An applicant';
    for (const person of await activeStaff(env, tools, ['principal', 'deputyPrincipal'])) {
      await tell(`app_${id}${stamp(application.decidedAt)}_${person.id}`, {
        toUid: person.id, kind: 'staff_application',
        title: 'Staff application waiting',
        body: `${name} is waiting for approval.`,
        sensitive: false, fromUid: uid, fromName: name,
        ref: { type: 'staff_application', id },
      });
    }
  } else if (event === 'discipline_report') {
    const report = await tools.read(env, `discipline_reports/${id}`);
    if (report?.reportedBy !== uid || report.state !== 'pending') throw nothing();
    const who = report.reportedByName || 'Staff member';
    for (const person of await activeStaff(env, tools, ['registrar'])) {
      if (person.id === uid) continue;
      await tell(`report_${id}_${person.id}`, {
        toUid: person.id, kind: 'discipline_report_filed',
        title: 'New discipline report',
        body: `${who} reported ${report.studentName || 'a student'}.`,
        sensitive: true, fromUid: uid, fromName: who,
        ref: { type: 'discipline_report', id },
      });
    }
  } else if (event === 'requested' || event === 'decided') {
    const action = await tools.read(env, `pending_actions/${id}`);
    if (!action || !SENIORS.includes(action.senior)) throw nothing();
    const summary = String(action.summary || 'Open CONFIGSCH to view it.').slice(0, 1000);
    const ref = { type: 'pending_action', id };
    if (event === 'requested') {
      if (action.status !== 'pending' || action.requestedBy !== uid) throw nothing();
      const name = action.requestedByName || 'An assistant';
      for (const person of await activeStaff(env, tools, [action.senior])) {
        await tell(`req_${id}_${person.id}`, {
          toUid: person.id, kind: 'approval_request',
          title: 'Approval waiting', body: summary,
          sensitive: true, fromUid: uid, fromName: name, ref,
        });
      }
    } else {
      if (!['approved', 'rejected'].includes(action.status) || action.decidedBy !== uid) {
        throw nothing();
      }
      const staff = await tools.read(env, `staff/${uid}`);
      const reason = action.status === 'rejected' && action.reason
        ? `\nReason: ${action.reason}` : '';
      await tell(`dec_${id}`, {
        toUid: action.requestedBy, kind: 'verification_result',
        title: `Request ${action.status}`,
        body: `${summary}${reason}`.slice(0, 1000),
        sensitive: true, fromUid: uid, fromName: staff?.name || 'Staff member', ref,
      });
    }
  } else {
    throw new HttpError(400, 'Unknown event.');
  }
  return Response.json({ notified, pushSent });
}

export const activeWith = activeStaff;

export { deliver } from './approval_events_delivery.js';
export { tell } from './approval_events_tell.js';
