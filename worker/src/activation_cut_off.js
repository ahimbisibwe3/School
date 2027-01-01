// Cuts a student's account off: the sign-in is deleted, the link and the
// owner record are removed (so the number can be activated again) and any
// unused code is voided. Used by reset and block.

import { deleteUser } from './auth_admin.js';
import { dropLink } from './form_link.js';

export async function cutOff(env, tools, key, admin) {
  await dropLink(env, tools, key); // a link sent earlier stops working
  const owner = await tools.read(env, `student_link_owners/${key}`);
  if (!owner?.uid) return;
  const link = await tools.read(env, `student_links/${owner.uid}`);
  if (link?.username) await tools.deleteDocument(env, `student_usernames/${link.username}`);
  await tools.deleteDocument(env, `student_links/${owner.uid}`);
  await tools.deleteDocument(env, `student_deletions/${owner.uid}`);
  await tools.deleteDocument(env, `student_link_owners/${key}`);
  await tools.deleteDocument(env, `activation_codes/${key}`);
  await (tools.deleteUser ?? deleteUser)(env, owner.uid);
  console.log(`student account cut off ${key} by ${admin}`);
}
