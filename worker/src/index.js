// Gatekeeper for a private R2 bucket. PUT/GET/DELETE
// /files/subjects/{subjectId}/content/{name} and
// /files/public/{uid}/{postId}/{name}; UHPAB in uhpab.js. Auth: Bearer ID
// token (staff, tutors, and students with a linked account). No endpoint accepts a bare admission number. Staff and tutor records
// are read as the caller, so rules apply; a linked student account is read
// with the service account only.

import { HttpError } from './common.js';
import { fees } from './fees.js';
import { circular } from './circular.js';
import { studentCircularFile } from './circular_file.js';
import { uhpabResults } from './uhpab.js';
import { admissions } from './admissions.js';
import { incrementCounter, mergeDocument } from './service_account.js';
import { json } from './file_store.js';
import { withCors } from './cors.js';
import { scheduled } from './scheduled.js';
import { notificationTools } from './route_tools.js';
import { deviceRoute } from './routes_devices.js';
import { studentRoute } from './routes_students.js';
import { notificationRoute } from './routes_notifications.js';
import { placementRoute } from './routes_placements.js';
import { stockRoute } from './routes_stock.js';
import { fileRoute } from './routes_files.js';
import { classworkRoute } from './classwork.js';
import { studentTools } from './route_tools.js';
import { sendPush } from './fcm.js';

async function handle(request, env) {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204 });
  const { pathname } = new URL(request.url);
  if (pathname === '/fees') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return fees(request, env);
  }
  if (pathname === '/circular') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return circular(request, env);
  }
  if (pathname === '/circular/file') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return studentCircularFile(request, env);
  }
  if (pathname === '/uhpab') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return uhpabResults(request, env);
  }
  const routed = deviceRoute(request, env, pathname) ??
    studentRoute(request, env, pathname) ??
    classworkRoute(request, env, pathname, { ...studentTools, sendPush });
  if (routed) return routed;
  if (pathname.startsWith('/admissions/')) {
    return admissions(request, env, pathname,
      { ...notificationTools, increment: incrementCounter, mergeDocument });
  }
  return notificationRoute(request, env, pathname) ??
    stockRoute(request, env, pathname) ??
    placementRoute(request, env, pathname) ??
    fileRoute(request, env, pathname);
}

export default {
  async fetch(request, env) {
    let response;
    try {
      response = await handle(request, env);
    } catch (e) {
      if (!(e instanceof HttpError)) console.error(e);
      response = json(e.status || 500, {
        error: e instanceof HttpError ? e.message : 'Something went wrong.',
      });
    }
    return withCors(request, env, response);
  },

  scheduled,
};
