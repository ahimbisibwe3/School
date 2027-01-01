// Part of admissions_letter.js: split out so each file stays short. admissions_letter.js re-exports it.
import { HttpError } from './common.js';

const TRACK = /^[A-Za-z0-9_]{1,40}$/;

/** New students start in Year 1, Semester 1 of their programme. */

export const classKeyFor = (track) => `${track}_Y1S1`;

/** What the Bursar set for the class; a 409 if the class is not set up. */

export async function classSetup(env, tools, track) {
  const saved = TRACK.test(track ?? '') ? await tools.read(env, `class_tuition/${classKeyFor(track)}`) : null;
  if (!saved || !(Number(saved.tuition) > 0)) {
    throw new HttpError(409, 'The Bursar has not set up this class yet.');
  }
  const lines = Array.isArray(saved.lines) && saved.lines.length > 0
    ? saved.lines.map((l) => ({ name: String(l.name), amount: Number(l.amount) }))
    : [{ name: 'Tuition', amount: Number(saved.tuition) }];
  const items = (list) => (Array.isArray(list) ? list : [])
    .map((r) => ({ id: String(r.id ?? ''), name: String(r.name), quantity: String(r.quantity) }));
  const requirements = items(saved.requirements);
  // Letters are for new students, so they carry these on top.
  const newStudentItems = items(saved.newStudentItems);
  return {
    tuition: Number(saved.tuition), lines, requirements, newStudentItems, autoConfirm: saved.autoConfirm === true,
  };
}

/** The setup as one string, to tell whether the Bursar changed it. */

export const setupKey = (setup) => JSON.stringify([setup.tuition, setup.lines, setup.requirements,
  ...(setup.newStudentItems?.length ? [setup.newStudentItems] : [])]);

export async function openApplication(env, tools, id) {
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  return record;
}

export function mustBeOpen(record) {
  if (record.admittedNumber) throw new HttpError(409, `Already admitted as ${record.admittedNumber}.`);
  if (record.stage === 'rejected') {
    throw new HttpError(409, 'This application was rejected. Reopen it before admitting.');
  }
}

/** The Registrar's office saves the letter's own details; the class fills the rest. */
