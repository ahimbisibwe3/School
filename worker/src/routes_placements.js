// Clinical placement routes (the Registrar).

import { HttpError } from './common.js';
import { assignPlacement } from './placements.js';
import { notificationTools } from './route_tools.js';

const HANDLERS = {
  '/placements/assign': assignPlacement,
};

export function placementRoute(request, env, pathname) {
  const handler = HANDLERS[pathname];
  if (!handler) return null;
  if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
  return handler(request, env, notificationTools);
}
