import { HttpError } from './common.js';
import { REPLACEMENT_EVENTS, REQUEST_BODY_LIMIT, TERMINATION_EVENTS } from './director_events_constants.js';

// Here the record is the other Director's staff record.
const STAFF_EVENTS = {
  leader_handed_over: {
    title: 'New Leading Director',
    body: (who) => `${who} handed over leadership of the Directors.`,
    holds: (target, caller, targetUid) =>
      caller.leading === false && caller.handedTo === targetUid &&
      target.role === 'director' && target.leading === true,
  },
  director_removed: {
    title: 'Director removed',
    body: (who) => `${who} removed a Director.`,
    holds: (target, caller) =>
      caller.leading === true && target.role === 'director' &&
      target.status === 'terminated' && target.terminatedBy === caller.uid,
    occurredAt: (target) => target.terminatedAt,
  },
  director_reinstated: {
    title: 'Director reinstated',
    body: (who) => `${who} reinstated a Director.`,
    holds: (target, caller) =>
      caller.leading === true && target.role === 'director' &&
      target.status === 'active' && target.reinstatedBy === caller.uid,
    occurredAt: (target) => target.reinstatedAt,
  },
};

export const GROUPS = [
  { events: TERMINATION_EVENTS, collection: 'principal_terminations', type: 'principal_termination' },
  { events: REPLACEMENT_EVENTS, collection: 'leader_replacements', type: 'leader_replacement' },
  { events: STAFF_EVENTS, collection: 'staff', type: 'director' },
];

export async function jsonBody(request) {
  const text = await request.text();
  if (text.length > REQUEST_BODY_LIMIT) throw new HttpError(413, 'Request is too large.');
  try {
    return JSON.parse(text);
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
}

export function bearerToken(request) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) {
    throw new HttpError(401, 'Sign in to use notifications.');
  }
  return header.slice(7);
}
