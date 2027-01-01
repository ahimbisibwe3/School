// Part of staff_notices.js: split out so each file stays short. staff_notices.js re-exports it.
import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { upload } from './file_store.js';
import { REQUEST_ID, canReachStudents, customStaff, json, noticeFileKey, studying, words } from './staff_notices_common.js';

// What a sender may choose. Everyone gets the classes (programme and year) and
// sets (programme and set number) that have students studying now, and nothing
// that names a person. The Registrar and the Bursar also get the students, with
// their ID, name and class/set, so they can write to one.
export async function staffNoticeTargets(request, env, tools) {
  const { staff } = await customStaff(request, env, tools);
  const rows = await tools.query(env, '', { from: [{ collectionId: 'students' }] });
  const studying_ = rows.filter(studying);
  const classes = new Map();
  const sets = new Map();
  for (const s of studying_) {
    classes.set(`${s.programType}_${Number(s.year)}`, {
      programme: s.programType, year: Number(s.year),
    });
    if (s.setNumber != null) {
      sets.set(`${s.programType}_${Number(s.setNumber)}`, {
        programme: s.programType, setNumber: Number(s.setNumber),
      });
    }
  }
  const answer = { classes: [...classes.values()], sets: [...sets.values()] };
  if (canReachStudents(staff)) {
    const students = studying_.map((s) => ({
      id: s.id, name: s.name, programme: s.programType, year: Number(s.year),
      setNumber: s.setNumber ?? null,
    }));
    students.sort((a, b) => String(a.name).localeCompare(String(b.name)));
    answer.students = students;
  }
  return json(answer);
}

// Which students a text names, for a public post: a student counts as named
// when every word of the name is in the text (two words or more). The sender
// gets back only the names found in the text they typed, never the list.
export async function staffNoticeNames(request, env, tools) {
  await customStaff(request, env, tools);
  const input = await jsonBody(request);
  if (typeof input.text !== 'string' || input.text.length > 20000) {
    throw new HttpError(400, 'Send the text to check.');
  }
  const inText = new Set(words(input.text));
  const rows = await tools.query(env, '', { from: [{ collectionId: 'students' }] });
  const named = [];
  for (const s of rows.filter(studying)) {
    const parts = words(s.name ?? '');
    if (parts.length >= 2 && parts.every((w) => inText.has(w)) && !named.includes(s.name)) {
      named.push(s.name);
    }
  }
  return json({ named });
}

export async function uploadStaffNoticeFile(request, env, tools, requestId, name) {
  const { uid } = await customStaff(request, env, tools);
  if (!REQUEST_ID.test(requestId) || !name || name === '.' || name === '..' ||
      name.length > 200 || /[\/\\\u0000-\u001f]/.test(name)) {
    throw new HttpError(400, 'That file name cannot be used.');
  }
  return upload(request, env, { key: noticeFileKey(requestId, name), name }, { uid });
}
