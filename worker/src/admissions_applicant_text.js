import { HttpError } from './common.js';

export function text(value, max, what, { min = 0 } = {}) {
  const clean = typeof value === 'string' ? value.trim() : '';
  if (clean.length < min || clean.length > max) {
    throw new HttpError(400, min > 0
      ? `Enter the ${what} (${min} to ${max} characters).`
      : `The ${what} is too long (${max} characters at most).`);
  }
  return clean;
}

export function day(value, what) {
  const ok = typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value) &&
    new Date(`${value}T00:00:00Z`).toISOString().slice(0, 10) === value;
  if (!ok) throw new HttpError(400, `Choose the ${what}.`);
  return value;
}

/** What the applicant is told once admitted. */
export function offerFrom(given) {
  if (!given || typeof given !== 'object') {
    throw new HttpError(400, 'Enter the admission details.');
  }
  const subjects = Array.isArray(given.subjects)
    ? given.subjects.map((s) => text(s, 80, 'subject', { min: 1 })) : [];
  if (subjects.length < 1 || subjects.length > 30) {
    throw new HttpError(400, 'List the subjects to study (1 to 30).');
  }
  return {
    semester: text(given.semester, 60, 'semester', { min: 1 }),
    className: text(given.className, 80, 'class', { min: 1 }),
    startDate: day(given.startDate, 'starting date'),
    subjects,
    requirements: text(given.requirements, 2000, 'requirements'),
    schoolInfo: text(given.schoolInfo, 2000, 'school information'),
  };
}

export async function tellApplicant(env, tools, id) {
  let devices = [];
  try {
    devices = await tools.query(env, `/admission_applications/${id}`, {
      from: [{ collectionId: 'devices' }],
    });
  } catch (error) {
    console.error('Applicant device lookup failed', error.message);
    return 0;
  }
  let sent = 0;
  for (const device of devices) {
    if (typeof device.token !== 'string') continue;
    try {
      const result = await tools.sendPush(env, device.token, {
        id: `adm_${id}`,
        title: 'Application update',
        body: 'Your CONFIGSCH application has an update. Open the app to see it.',
        sensitive: true,
        fromName: 'CONFIGSCH',
      });
      if (result.sent) sent++;
      if (result.invalid) {
        await tools.deleteDocument(env, `admission_applications/${id}/devices/${device.id}`);
      }
    } catch (error) {
      console.error('Applicant push failed', error.message);
    }
  }
  return sent;
}
