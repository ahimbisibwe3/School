// The student's `pinUntil` sign-in claim.

import { HttpError } from './common.js';
import { serviceToken } from './service_token.js';

// Sets a student's `pinUntil` sign-in claim (seconds since 1970; 0 clears it).
// The app refreshes its ID token afterwards and the rules read the claim.
// Needs the service account to be allowed to edit Firebase Auth users.
export async function setPinClaim(env, uid, pinUntil) {
  const token = await serviceToken(env, 'https://www.googleapis.com/auth/cloud-platform');
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/accounts:update`,
    {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        localId: uid,
        customAttributes: JSON.stringify(pinUntil > 0 ? { pinUntil } : {}),
      }),
    },
  );
  if (!res.ok) throw new HttpError(503, 'This service is unavailable. Try again.');
}
