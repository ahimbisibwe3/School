// POST /notifications/timetable-changed: after a timetable or the school
// calendar changes, a silent push tells phones to reset their lesson alerts.
// It carries no school data, and each phone reads only what the rules allow.

import { HttpError } from './common.js';
import { bearerToken } from './director_events_staff.js';

// Keep in step with ReminderRefresh.topic in the app.
export const TIMETABLE_TOPIC = 'school_timetable_changes';

export async function timetableChanged(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  if (!staff || staff.status !== 'active') {
    throw new HttpError(403, 'Only active staff can send this.');
  }
  return Response.json(await tools.sendSilent(env, TIMETABLE_TOPIC, { refresh: 'timetable' }));
}
