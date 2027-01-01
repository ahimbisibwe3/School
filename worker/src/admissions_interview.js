import { HttpError } from './common.js';
import { body, json, requireAdmissionsStaff, sha256 } from './admissions_common.js';
import { DEVICES_PER_APPLICATION } from './admissions_decision.js';
import { day, tellApplicant, text } from './admissions_applicant_text.js';

/**
 * The mark the applicant scored at the interview, from 0 to 100 with at most
 * one decimal place. A pass needs one; a "not admitted" may carry one.
 */
export function scoreFrom(value, { required }) {
  if (value === undefined || value === null || value === '') {
    if (required) throw new HttpError(400, 'Enter the interview score (0 to 100).');
    return null;
  }
  const score = typeof value === 'number' ? value : Number(value);
  if (!Number.isFinite(score) || score < 0 || score > 100 || Math.round(score * 10) !== score * 10) {
    throw new HttpError(400, 'The interview score must be from 0 to 100, with one decimal at most.');
  }
  return score;
}

/** The Registrar's office records how the interview went. */
export async function recordInterview(request, env, tools, id) {
  const staff = await requireAdmissionsStaff(request, env, tools);
  const given = await body(request);
  const result = given.result;
  if (result !== 'passed' && result !== 'not_admitted') {
    throw new HttpError(400, 'Choose the interview result.');
  }
  const note = result === 'not_admitted'
    ? text(given.note, 500, 'reason', { min: 2 })
    : text(given.note ?? '', 500, 'note');
  const date = given.date ? day(given.date, 'interview date') : '';
  const score = scoreFrom(given.score, { required: result === 'passed' });
  const record = await tools.read(env, `admission_applications/${id}`);
  if (record?.status !== 'submitted') throw new HttpError(404, 'Application not found.');
  if (record.admittedNumber) throw new HttpError(409, `Already admitted as ${record.admittedNumber}.`);
  const changed = record.interview?.result !== result || record.interview?.score !== score;
  const now = new Date();
  await tools.mergeDocument(env, `admission_applications/${id}`, {
    interview: { result, note, date, score, by: staff.uid, at: now },
    // Not admitted is a rejection, the same as the Registrar's Reject button.
    ...(result === 'not_admitted'
      ? {
        stage: 'rejected', stageBy: staff.uid, stageAt: now, rejectedAt: now,
        rejectionReason: note,
      }
      // A pass after a "not admitted" reopens the application.
      : record.stage === 'rejected'
        ? {
          stage: 'new', stageBy: staff.uid, stageAt: now, rejectedAt: null,
          rejectionReason: '',
        }
        : {}),
  });
  if (changed) await tellApplicant(env, tools, id);
  return json({ result });
}

export async function offerTemplate(request, env, tools) {
  await requireAdmissionsStaff(request, env, tools);
  const saved = await tools.read(env, 'admission_settings/offer');
  return json({
    requirements: saved?.requirements ?? '',
    schoolInfo: saved?.schoolInfo ?? '',
  });
}

/** The Registrar's wording that new admission letters start from. */
export async function saveOfferTemplate(request, env, tools) {
  const staff = await requireAdmissionsStaff(request, env, tools);
  const given = await body(request);
  const clean = {
    requirements: text(given.requirements, 2000, 'requirements'),
    schoolInfo: text(given.schoolInfo, 2000, 'school information'),
  };
  await tools.writeDocument(env, 'admission_settings/offer', {
    ...clean, updatedBy: staff.uid, updatedAt: new Date(),
  });
  return json(clean);
}

export async function registerApplicantDevice(env, tools, found, given) {
  const token = given.token;
  if (typeof token !== 'string' || token.length < 20 || token.length > 4096) {
    throw new HttpError(400, 'Invalid device.');
  }
  const key = (await sha256(token)).slice(0, 32);
  const path = `admission_applications/${found.id}/devices/${key}`;
  if (!(await tools.read(env, path))) {
    const existing = await tools.query(env, `/admission_applications/${found.id}`, {
      from: [{ collectionId: 'devices' }],
    });
    if (existing.length >= DEVICES_PER_APPLICATION) {
      throw new HttpError(409, 'Too many devices for this application.');
    }
  }
  await tools.writeDocument(env, path, { token, createdAt: new Date() });
  return json({ registered: true });
}
