// Deletes every Firebase Authentication user in the project.
// Used only by .github/workflows/reset-firebase-data.yml.
// Reads credentials from GOOGLE_APPLICATION_CREDENTIALS.
const { execSync } = require('child_process');
const root = execSync('npm root -g').toString().trim();
const admin = require(require('path').join(root, 'firebase-admin'));

const projectId = process.argv[2];
if (!projectId) {
  console.error('Usage: node tool/wipe_auth_users.js <project-id>');
  process.exit(1);
}

admin.initializeApp({ projectId });

(async () => {
  let total = 0;
  for (;;) {
    const page = await admin.auth().listUsers(1000);
    if (page.users.length === 0) break;
    const res = await admin.auth().deleteUsers(page.users.map((u) => u.uid));
    total += res.successCount;
    if (res.failureCount > 0) {
      console.error('Failed to delete', res.failureCount, 'users:', res.errors[0]);
      process.exit(1);
    }
  }
  console.log('Deleted', total, 'auth users from', projectId);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
