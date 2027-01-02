// The service functions handed to the route handlers.

import { verifyIdToken, verifyIdTokenClaims } from './token.js';
import { sendPush, sendSilent } from './fcm.js';
import { createUser, deleteUser, setEmail, verifyPassword } from './auth_admin.js';
import { createCustomToken } from './custom_token.js';
import {
  createDocument,
  deleteDocument,
  incrementCounter,
  query,
  read,
  setPinClaim,
  writeDocument,
} from './service_account.js';

export const studentTools = {
  verifyIdTokenClaims,
  read,
  query,
  createDocument,
  writeDocument,
  deleteDocument,
  increment: incrementCounter,
  setPinClaim,
  createUser,
  deleteUser,
  setEmail,
  verifyPassword,
  customToken: createCustomToken,
};

export const notificationTools = {
  verifyIdToken,
  verifyIdTokenClaims,
  read,
  query,
  createDocument,
  writeDocument,
  deleteDocument,
  sendPush,
  sendSilent,
};
