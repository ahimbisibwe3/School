// Part of suggestions.js: split out so each file stays short. suggestions.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { kampalaDay } from './fees.js';
import { tell } from './approval_events_tell.js';
import { DAILY_SUGGESTIONS, MAX_BODY, MAX_SUBJECT, clean, complainant, iso, people, repliesOf } from './suggestions_common.js';
import { allowedRecipients } from './suggestions_recipients.js';

export async function sendSuggestion(request, env, tools) {
  const me = await complainant(request, env, tools);
  const body = await jsonBody(request);
  const subject = clean(body.subject, MAX_SUBJECT);
  const text = clean(body.body, MAX_BODY);
  if (!subject || subject.length > MAX_SUBJECT || !text || text.length > MAX_BODY) {
    throw new HttpError(400, `Write a title and a message (up to ${MAX_BODY} characters).`);
  }
  const to = (await allowedRecipients(env, tools, me.student))
    .find((r) => r.uid === body.toUid);
  if (!to) throw new HttpError(400, 'Choose who to write to from the list.');

  const used = await tools.increment(
    env, `claim_attempts/suggestion_${me.uid}_${kampalaDay()}`, 'failures', 1);
  if (used > DAILY_SUGGESTIONS) {
    throw new HttpError(429,
      `You have sent ${DAILY_SUGGESTIONS} suggestions today. Try again tomorrow.`);
  }

  const id = crypto.randomUUID();
  const now = new Date();
  const record = {
    fromUid: me.uid, fromKind: me.kind, fromName: me.fromName,
    admissionKey: me.admissionKey,
    studentName: me.student.name || 'Student',
    classLabel: `${me.student.programType} year ${me.student.year}`,
    toUid: to.uid, toRole: to.role, toName: to.name,
    subject, body: text, status: 'open',
    createdAt: now, lastMessageAt: now, lastReplyAt: null, complainantSeenAt: now,
  };
  await tools.createDocument(env, 'suggestions', id, record);
  try {
    await tell(env, tools, await people(env, tools, record), (person) => ({
      id: `sug_${id}_${person.id}`, kind: 'suggestion_received',
      title: 'New suggestion box message',
      body: 'Someone wrote to you in the suggestion box.',
      fromUid: me.uid, fromName: 'Suggestion box', ref: { type: 'suggestion', id },
    }));
  } catch (error) {
    console.error('Suggestion alert failed', error.message);
  }
  return Response.json({ id });
}

export async function mySuggestions(request, env, tools) {
  const me = await complainant(request, env, tools);
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'suggestions' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'fromUid' }, op: 'EQUAL', value: { stringValue: me.uid },
      },
    },
  });
  const suggestions = [];
  for (const s of rows) {
    const replies = await repliesOf(env, tools, s.id);
    const unread = s.lastReplyAt && (!s.complainantSeenAt ||
      new Date(s.lastReplyAt) > new Date(s.complainantSeenAt));
    suggestions.push({
      id: s.id, subject: s.subject, body: s.body, toName: s.toName, toRole: s.toRole,
      status: s.status, createdAt: iso(s.createdAt), unread: Boolean(unread),
      replies: replies.map((r) => ({ ...r, createdAt: iso(r.createdAt) })),
    });
  }
  suggestions.sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)));
  return Response.json({
    suggestions, unread: suggestions.filter((s) => s.unread).length,
  });
}
