import { followReentry } from './student_recovery.js';
import { json, signedIn } from './student_account.js';

export async function studentStatus(request, env, tools) {
  const { sub } = await signedIn(request, env, tools);
  const link = await followReentry(
    env, tools, sub, await tools.read(env, `student_links/${sub}`));
  return json({ linked: !!link });
}
