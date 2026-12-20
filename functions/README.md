# Cloud Functions (reserved for future work)

There is currently no Cloud Function source in this directory. Push delivery
for signed-in staff and tutors is implemented by the Cloudflare Worker at
`worker/src/notifications.js`; its FCM credential is supplied through the
Worker's `FIREBASE_SERVICE_ACCOUNT` secret. `firebase.json` intentionally has no
`functions` block.

If Cloud Functions are implemented later, add their source and deployment
configuration deliberately, and update this note.
