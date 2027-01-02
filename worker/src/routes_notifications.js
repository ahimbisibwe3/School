// Notification routes.

import { HttpError } from './common.js';
import {
  notificationRecipients,
  registerNotificationDevice,
  sendNotification,
  unregisterNotificationDevice,
} from './notifications.js';
import { directorEvent } from './director_events.js';
import { approvalEvent } from './approval_events.js';
import { timetableChanged } from './timetable_changed.js';
import { notificationTools } from './route_tools.js';

export function notificationRoute(request, env, pathname) {
  if (pathname === '/notifications/recipients') {
    if (request.method !== 'GET') throw new HttpError(405, 'Method not allowed.');
    return notificationRecipients(request, env, notificationTools);
  }
  if (pathname === '/notifications/devices') {
    if (request.method === 'POST') {
      return registerNotificationDevice(request, env, notificationTools);
    }
    if (request.method === 'DELETE') {
      return unregisterNotificationDevice(request, env, notificationTools);
    }
    throw new HttpError(405, 'Method not allowed.');
  }
  if (pathname === '/notifications/director-events') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return directorEvent(request, env, notificationTools);
  }
  if (pathname === '/notifications/approval-events') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return approvalEvent(request, env, notificationTools);
  }
  if (pathname === '/notifications/timetable-changed') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return timetableChanged(request, env, notificationTools);
  }
  if (pathname === '/notifications') {
    if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
    return sendNotification(request, env, notificationTools);
  }
}
