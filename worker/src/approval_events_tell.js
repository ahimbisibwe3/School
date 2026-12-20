import { deliver } from './approval_events_delivery.js';

/**
 * One notice (kept) and one push for each person in [recipients]; [make]
 * returns { id, kind, title, body, fromUid, fromName, ref } for a person. Uses
 * the same delivery as the approval events, and fixed ids make repeats harmless.
 */
export async function tell(env, tools, recipients, make) {
  let notified = 0;
  let pushSent = 0;
  for (const person of recipients) {
    const n = make(person);
    pushSent += await deliver(env, tools, n.id, {
      toUid: person.id, kind: n.kind, title: n.title, body: n.body,
      sensitive: true, fromUid: n.fromUid, fromName: n.fromName, ref: n.ref,
    });
    notified++;
  }
  return { notified, pushSent };
}
