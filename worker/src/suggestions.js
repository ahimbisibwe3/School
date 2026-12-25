// The suggestion box: a student or parent/guardian writes to the Registrar,
// the Principal, the Deputy or a tutor of the student's class.
//
//   GET  /suggestions/recipients      who the signed-in person may write to
//   POST /suggestions                 {toUid, subject, body}
//   GET  /suggestions                 the person's own, with replies
//   POST /suggestions/{id}/reply      the person adds a message
//   POST /suggestions/{id}/withdraw   the person withdraws it
//   POST /suggestions/{id}/seen       the person has read the replies
//   POST /suggestions/{id}/staff-reply   the recipient answers
//   POST /suggestions/{id}/status        the recipient marks it seen/resolved
//
// Only this Worker writes suggestions; the app reads the recipient's side
// from Firestore under rules that allow only the chosen recipient. Directors,
// the Bursar and every other position can be neither chosen nor read them.

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { kampalaDay } from './fees.js';
import { STUDYING, guardianStudent, studentLink, studentSession } from './student_session.js';
import { caller, ID } from './questions.js';
import { tell } from './approval_events_tell.js';

export const DAILY_SUGGESTIONS = 3;
const MAX_SUBJECT = 100;
const MAX_BODY = 2000;
const ROLES = { registrar: 'registrar', principal: 'principal', deputyPrincipal: 'deputyPrincipal' };

const clean = (v, max) => (typeof v === 'string' ? v.trim() : '').slice(0, max + 1);

async function autoVerifyOn(env, tools, senior) {
  const switches = await tools.read(env, 'settings/autoVerify');
  return (switches?.[senior] ?? true) === true;
}

// The student or guardian writing. Never trusts the request for who.
export async function complainant(request, env, tools) {
  const claims = await caller(request, env, tools);
  const link = await studentLink(env, claims.sub, tools.read);
  let session;
  let kind;
  if (link) {
    session = await studentSession(env, claims, link, tools.read);
    kind = 'student';
  } else if (claims.guardianOf) {
    session = await guardianStudent(env, claims, tools.read);
    kind = 'guardian';
  } else {
    throw new HttpError(403, 'Only students and their parents can use the suggestion box.');
  }
  if (!STUDYING.includes(session.student.status)) {
    throw new HttpError(403, 'You do not have access.');
  }
  const name = session.student.name || 'Student';
  return {
    uid: claims.sub,
    kind,
    student: session.student,
    admissionKey: session.admissionKey,
    fromName: kind === 'guardian' ? `Parent of ${name}` : name,
  };
}

// Registrar, Principal, Deputy, and tutors teaching the student's class.
export async function allowedRecipients(env, tools, student) {
  const out = [];
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  for (const s of staff) {
    if (s.status === 'active' && ROLES[s.role]) {
      out.push({ uid: s.id, name: s.name || 'Staff', role: s.role });
    }
  }
  const assignments = await tools.query(env, '', {
    from: [{ collectionId: 'tutor_assignments' }],
  });
  const classOf = new Map();
  const tutors = new Map();
  for (const a of assignments) {
    if (typeof a.subjectId !== 'string' || typeof a.tutorId !== 'string') continue;
    if (!classOf.has(a.subjectId)) {
      const subject = await tools.read(env, `subjects/${a.subjectId}`);
      classOf.set(a.subjectId, subject
        && subject.programType === student.programType && subject.year === student.year);
    }
    if (!classOf.get(a.subjectId) || tutors.has(a.tutorId)) continue;
    const tutor = await tools.read(env, `tutors/${a.tutorId}`);
    if (tutor?.status === 'active') {
      tutors.set(a.tutorId, true);
      out.push({ uid: a.tutorId, name: tutor.name || 'Tutor', role: 'tutor' });
    }
  }
  return out;
}

export async function suggestionRecipients(request, env, tools) {
  const me = await complainant(request, env, tools);
  const list = await allowedRecipients(env, tools, me.student);
  return Response.json({ recipients: list });
}

// Who may open and answer a suggestion addressed to [toUid] as [toRole]:
// the person themselves, and for the Registrar also an assistant while the
// Registrar's Auto-verify is on.
export async function canHandle(env, tools, uid, suggestion) {
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status === 'active') {
    if (suggestion.toRole === 'registrar') {
      if (staff.role === 'registrar') return true;
      return Array.isArray(staff.roles) && staff.roles.includes('registrarAssistant')
        && await autoVerifyOn(env, tools, 'registrar');
    }
    return suggestion.toUid === uid && staff.role === suggestion.toRole;
  }
  if (suggestion.toRole === 'tutor' && suggestion.toUid === uid) {
    return (await tools.read(env, `tutors/${uid}`))?.status === 'active';
  }
  return false;
}

async function people(env, tools, suggestion) {
  if (suggestion.toRole !== 'registrar') return [{ id: suggestion.toUid }];
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  const assisted = await autoVerifyOn(env, tools, 'registrar');
  return staff.filter((s) => s.status === 'active' && (s.role === 'registrar' ||
    (assisted && Array.isArray(s.roles) && s.roles.includes('registrarAssistant'))));
}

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

async function repliesOf(env, tools, id) {
  const rows = await tools.query(env, `/suggestions/${id}`, {
    from: [{ collectionId: 'replies' }],
  });
  return rows
    .map((r) => ({ id: r.id, fromKind: r.fromKind, fromName: r.fromName, body: r.body,
      createdAt: r.createdAt }))
    .sort((a, b) => String(a.createdAt).localeCompare(String(b.createdAt)));
}

const iso = (v) => (v instanceof Date ? v.toISOString() : v ?? null);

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

async function own(env, tools, me, id) {
  if (!ID.test(id)) throw new HttpError(404, 'Not found.');
  const s = await tools.read(env, `suggestions/${id}`);
  if (!s || s.fromUid !== me.uid) throw new HttpError(404, 'Not found.');
  return s;
}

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

async function handler(request, env, tools, id) {
  const claims = await caller(request, env, tools);
  if (!ID.test(id)) throw new HttpError(404, 'Not found.');
  const s = await tools.read(env, `suggestions/${id}`);
  if (!s || !(await canHandle(env, tools, claims.sub, s))) {
    throw new HttpError(403, 'You do not have access.');
  }
  return { uid: claims.sub, s };
}

export async function staffReply(request, env, tools, id) {
  const { uid, s } = await handler(request, env, tools, id);
  const text = clean((await jsonBody(request)).body, MAX_BODY);
  if (!text || text.length > MAX_BODY) throw new HttpError(400, 'Write a reply.');
  const staff = await tools.read(env, `staff/${uid}`) ?? await tools.read(env, `tutors/${uid}`);
  const now = new Date();
  await tools.createDocument(env, `suggestions/${id}/replies`, crypto.randomUUID(), {
    fromKind: 'staff', fromName: staff?.name || 'The school', body: text, createdAt: now,
  });
  await tools.writeDocument(env, `suggestions/${id}`, {
    ...s, status: s.status === 'open' ? 'seen' : s.status,
    lastMessageAt: now, lastReplyAt: now,
  });
  // A notice would have to be readable in the app; the reply is told by a
  // private push (no text, no names) and a banner when the person next looks.
  try {
    await deliverPrivatePush(env, tools, s.fromUid);
  } catch (error) {
    console.error('Suggestion reply push failed', error.message);
  }
  return Response.json({ ok: true });
}

export async function setStatus(request, env, tools, id) {
  const { s } = await handler(request, env, tools, id);
  const status = (await jsonBody(request)).status;
  if (!['seen', 'resolved'].includes(status) || s.status === 'withdrawn') {
    throw new HttpError(400, 'Choose seen or resolved.');
  }
  await tools.writeDocument(env, `suggestions/${id}`, { ...s, status });
  return Response.json({ ok: true });
}

// Always the generic "private message" alert: it never carries text.
async function deliverPrivatePush(env, tools, uid) {
  const devices = await tools.query(env, `/notification_devices/${uid}`, {
    from: [{ collectionId: 'tokens' }],
  });
  for (const device of devices) {
    if (typeof device.token !== 'string') continue;
    const result = await tools.sendPush(env, device.token, {
      id: `sugpush_${uid}`, title: '', body: '', sensitive: true, fromName: 'the school',
    });
    if (result.invalid) {
      await tools.deleteDocument(env, `notification_devices/${uid}/tokens/${device.id}`);
    }
  }
}

