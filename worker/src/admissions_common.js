// Helpers shared by the admission endpoints.

import { HttpError } from './common.js';

const BODY_MAX = 8000;

export const json = (data, status = 200) => Response.json(data, { status });

export async function body(request) {
  const value = await request.text();
  if (value.length > BODY_MAX) throw new HttpError(413, 'Request is too large.');
  try {
    const parsed = JSON.parse(value);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) throw new Error();
    return parsed;
  } catch {
    throw new HttpError(400, 'Invalid request.');
  }
}

export async function sha256(value) {
  const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export const address = async (request) =>
  (await sha256(request.headers.get('CF-Connecting-IP') || 'unknown')).slice(0, 32);

/** The active staff member calling, if [allowed] accepts them. */
export async function staffCaller(request, env, tools, allowed, message) {
  const header = request.headers.get('Authorization') || '';
  if (!header.startsWith('Bearer ')) throw new HttpError(401, 'Sign in to continue.');
  const uid = await tools.verifyIdToken(header.slice(7), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  if (staff?.status !== 'active' || !allowed(staff)) throw new HttpError(403, message);
  return { uid, ...staff };
}

export const holds = (staff, role) =>
  staff.role === 'staffMember' && (staff.roles ?? []).includes(role);

const registrarsOffice = (staff) =>
  staff.role === 'registrar' || holds(staff, 'registrarAssistant');

export const requireAdmissionsStaff = (request, env, tools) => staffCaller(
  request, env, tools, registrarsOffice,
  'Only the Registrar’s office can see applications.');
