// Part of director_events.js: tells each other Director by in-app notice and a
// private push. Moved out of directorEvent unchanged so each file stays short.
import { HttpError } from './common.js';

export async function announceToDirectors(env, tools, announcement) {
  const { directors, body, event, group, proposalId, occurrence, caller, uid, record } =
    announcement;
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
  return { notified, pushSent };
}
