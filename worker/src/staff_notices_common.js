// Part of staff_notices.js: split out so each file stays short. staff_notices.js re-exports it.
import { HttpError } from './common.js';
import { signedIn } from './student_account.js';
import { STUDYING } from './student_session.js';

// A guard against spam: one sender, one day (Kampala time).
export const DAILY_LIMIT = 20;

export const dayKey = () => new Date(Date.now() + 3 * 3600 * 1000).toISOString().slice(0, 10);

export const REQUEST_ID = /^[A-Za-z0-9_-]{16,80}$/;

export const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

export const noticeFileKey = (requestId, name) => `student-notices/${requestId}/${name}`;

// Custom-position staff, the Registrar, the Bursar, the Principal and the
// Deputy send files and notices.
const SENDERS = ['staffMember', 'registrar', 'bursar', 'principal', 'deputyPrincipal'];

// Only these may see student names or write to one student. Custom staff reach
// a class or a set (programme, year and set), never a person.
const STUDENT_LEVEL = ['registrar', 'bursar', 'principal', 'deputyPrincipal'];

export const SENDER_TITLES = { principal: 'Principal', deputyPrincipal: 'Deputy Principal' };

export const canReachStudents = (staff) => STUDENT_LEVEL.includes(staff.role);

export async function customStaff(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const staff = await tools.read(env, `staff/${sub}`);
  if (staff?.status !== 'active' || !SENDERS.includes(staff.role)) {
    throw new HttpError(403, 'Only staff with a position, the Registrar, the Bursar, the Principal or the Deputy can send this.');
  }
  return { uid: sub, staff };
}

export const studying = (s) =>
  STUDYING.includes(s.status ?? 'active') && !s.movedTo;

export const words = (text) => String(text).toLowerCase()
  .split(/[^\p{L}\p{N}]+/u).filter(Boolean);

export function validDay(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}
