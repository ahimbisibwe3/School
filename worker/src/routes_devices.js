// Device, access code and account kind routes.

import { HttpError } from './common.js';
import { verifyIdTokenClaims } from './token.js';
import { cancelAccess, issueCodeForOther } from './recovery.js';
import {
  accessCodeStatus,
  confirmCode,
  createOrChangeCode,
  deviceStatus,
  listDevices,
  registerDevice,
  removeDevice,
} from './devices.js';
import { checkKind, recordKind, resetDevice } from './account_kind.js';
import {
  deleteDocument,
  query,
  read,
  updateDocuments,
  writeDocument,
} from './service_account.js';
import { cancelDeletion, deletionStatus, requestDeletion } from './account_deletion.js';

const deviceTools = { verifyIdTokenClaims, read, query, writeDocument, deleteDocument };

export function deviceRoute(request, env, pathname) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  if (pathname === '/device/status') {
    only('POST');
    return deviceStatus(request, env, deviceTools);
  }
  if (pathname === '/device/register') {
    only('POST');
    return registerDevice(request, env, deviceTools);
  }
  if (pathname === '/devices') {
    only('GET');
    return listDevices(request, env, deviceTools);
  }
  if (pathname.startsWith('/device/')) {
    only('DELETE');
    const id = decodeURIComponent(pathname.slice('/device/'.length));
    return removeDevice(request, env, deviceTools, id);
  }
  if (pathname === '/access-code') {
    if (request.method === 'GET') return accessCodeStatus(request, env, deviceTools);
    only('POST');
    return createOrChangeCode(request, env, deviceTools);
  }
  if (pathname === '/access-code/issue') {
    only('POST');
    return issueCodeForOther(request, env, deviceTools);
  }
  if (pathname === '/access-code/cancel') {
    only('POST');
    return cancelAccess(request, env, deviceTools);
  }
  if (pathname === '/access-code/confirm') {
    only('POST');
    return confirmCode(request, env, deviceTools);
  }
  if (pathname === '/account/delete-request') {
    only('POST');
    return requestDeletion(request, env, deviceTools);
  }
  if (pathname === '/account/delete-cancel') {
    only('POST');
    return cancelDeletion(request, env, deviceTools);
  }
  if (pathname === '/account/delete-status') {
    only('POST');
    return deletionStatus(request, env, deviceTools);
  }
  if (pathname === '/account/kind/check') {
    only('POST');
    return checkKind(request, env, deviceTools);
  }
  if (pathname === '/account/kind') {
    only('POST');
    return recordKind(request, env, deviceTools);
  }
  if (pathname === '/account/kind/reset') {
    only('POST');
    return resetDevice(request, env, deviceTools);
  }
}
