import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { directorEvent } from '../src/director_events.js';
import {
  env,
  post,
  toolsFor,
  director,
} from './_director_events_helpers.js';

export const principal = { status: 'active', role: 'principal', name: 'The Principal' };

export const deputy = { status: 'active', role: 'deputyPrincipal', name: 'The Deputy' };

// `caller` is the record of the signed-in person (uid dir-1).
export const run = async ({ event, id, caller, record, path }) => {
  const tools = toolsFor({ caller });
  const read = tools.read;
  tools.read = async (e, p) => (p === 'staff/dir-1' ? read(e, p) : record[p] ?? null);
  const response = await directorEvent(post({ event, proposalId: id }), env, tools);
  return { tools, result: await response.json(), path };
};
