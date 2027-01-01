// Part of suggestions.js: split out so each file stays short. suggestions.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { kampalaDay } from './fees.js';
import { tell } from './approval_events_tell.js';
import { DAILY_FOLLOW_UPS, MAX_BODY, clean, complainant, own, people } from './suggestions_common.js';

export async function complainantAct(request, env, tools, id, action) {
  const me = await complainant(request, env, tools);
  const s = await own(env, tools, me, id);
  const now = new Date();
  if (action === 'seen') {
    await tools.writeDocument(env, `suggestions/${id}`, { ...s, complainantSeenAt: now });
    return Response.json({ ok: true });
  }
  if (s.status === 'withdrawn') throw new HttpError(409, 'This was withdrawn.');
  if (action === 'withdraw') {
    await tools.writeDocument(env, `suggestions/${id}`, { ...s, status: 'withdrawn' });
    return Response.json({ ok: true });
  }
  const text = clean((await jsonBody(request)).body, MAX_BODY);
  if (!text || text.length > MAX_BODY) throw new HttpError(400, 'Write a message.');
  const sent = await tools.increment(
    env, `claim_attempts/suggestionReply_${me.uid}_${kampalaDay()}`, 'failures', 1);
  if (sent > DAILY_FOLLOW_UPS) {
    throw new HttpError(429,
      `You have sent ${DAILY_FOLLOW_UPS} replies today. Try again tomorrow.`);
  }
  await tools.createDocument(env, `suggestions/${id}/replies`, crypto.randomUUID(), {
    fromKind: me.kind, fromName: me.fromName, body: text, createdAt: now,
  });
  await tools.writeDocument(env, `suggestions/${id}`, {
    ...s, status: s.status === 'resolved' ? 'open' : s.status,
    lastMessageAt: now, complainantSeenAt: now,
  });
  try {
    await tell(env, tools, await people(env, tools, s), (person) => ({
      id: `sugr_${id}_${now.getTime()}_${person.id}`, kind: 'suggestion_received',
      title: 'New suggestion box message',
      body: 'There is a new message in the suggestion box.',
      fromUid: me.uid, fromName: 'Suggestion box', ref: { type: 'suggestion', id },
    }));
  } catch (error) {
    console.error('Suggestion alert failed', error.message);
  }
  return Response.json({ ok: true });
}
