import { HttpError } from './common.js';
import { PROPOSAL_ID_PATTERN } from './director_events_constants.js';
import { GROUPS, bearerToken, jsonBody } from './director_events_staff.js';

/**
 * A Director announces a key event to the other active Directors. Each gets a
 * private in-app notice and a push whose text is hidden. The notice id is fixed
 * by event, proposal, sender and recipient, so a repeat call changes nothing.
 */
export async function directorEvent(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  const isDirector = staff?.role === 'director';
  const isPrincipalLevel = staff?.role === 'principal' || staff?.role === 'deputyPrincipal';
  if (!staff || staff.status !== 'active' || !(isDirector || isPrincipalLevel)) {
    throw new HttpError(403, 'Only an active Director can send this.');
  }
  const caller = {
    uid,
    role: staff.role,
    name: staff.name || 'A Director',
    leading: staff.leading === true,
    handedTo: staff.handedTo,
  };

  const body = await jsonBody(request);
  const group = GROUPS.find((g) => Object.hasOwn(g.events, body?.event ?? ''));
  const event = group?.events[body.event];
  const proposalId = body?.proposalId;
  if (!event || typeof proposalId !== 'string' || !PROPOSAL_ID_PATTERN.test(proposalId)) {
    throw new HttpError(400, 'Unknown event.');
  }
  // The Principal and the Deputy may send only the events made for them.
  if (!isDirector && event.by !== 'principalLevel') {
    throw new HttpError(403, 'Only an active Director can send this.');
  }
  const record = await tools.read(env, `${group.collection}/${proposalId}`);
  if (!record || !event.holds(record, caller, proposalId)) {
    throw new HttpError(409, 'That has not happened, so nobody was told.');
  }
  // A handover, removal or return can happen to the same person again, so each
  // is told apart by when it was made.
  const when = body.event === 'leader_handed_over'
    ? staff.updatedAt
    : event.occurredAt?.(record);
  const occurrence = when
    ? `_${new Date(when).toISOString().replace(/[^0-9]/g, '')}`
    : '';

  const accounts = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  const directors = accounts.filter((a) =>
    a.role === 'director' && a.status === 'active' && a.id !== uid);

  let notified = 0;
  let pushSent = 0;
  for (const director of directors) {
    const noticeId = `dir_${body.event}_${proposalId}${occurrence}_${uid}_${director.id}`;
    const created = await tools.createDocument(env, 'notices', noticeId, {
      toUid: director.id,
      kind: 'director_event',
      title: event.title,
      body: event.body(caller.name, record),
      sensitive: true,
      fromUid: uid,
      fromName: caller.name,
      createdAt: new Date(),
      readAt: null,
      ref: { type: group.type, id: proposalId },
    });
    if (!created) continue; // already announced
    notified++;

    let devices = [];
    try {
      devices = await tools.query(env, `/notification_devices/${director.id}`, {
        from: [{ collectionId: 'tokens' }],
      });
    } catch (error) {
      // The in-app notice is durable even if token lookup is temporarily down.
      console.error('Director device lookup failed', error.message);
      continue;
    }
    for (const device of devices) {
      if (typeof device.token !== 'string') continue;
      try {
        const result = await tools.sendPush(env, device.token, {
          id: noticeId,
          title: event.title,
          body: event.body(caller.name, record),
          sensitive: true,
          fromName: caller.name,
        });
        if (result.sent) pushSent++;
        if (result.invalid) {
          await tools.deleteDocument(
            env,
            `notification_devices/${director.id}/tokens/${device.id}`,
          );
        }
      } catch (error) {
        if (error instanceof HttpError && error.status < 500) throw error;
        console.error('Director push delivery failed', error.message);
      }
    }
  }
  return Response.json({ notified, pushSent });
}
