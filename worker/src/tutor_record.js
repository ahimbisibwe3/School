// A tutor is a staff member holding the `tutor` role; the staff record decides
// (status included).

export const holdsTutorRole = (staff) =>
  staff?.role === 'staffMember' && Array.isArray(staff.roles) && staff.roles.includes('tutor');

// The record that decides whether [uid] is an active tutor, or null.
export async function readTutor(env, tools, uid) {
  const staff = await tools.read(env, `staff/${uid}`);
  return holdsTutorRole(staff) ? staff : null;
}

export async function activeTutor(env, tools, uid) {
  const tutor = await readTutor(env, tools, uid);
  return tutor?.status === 'active' ? tutor : null;
}
