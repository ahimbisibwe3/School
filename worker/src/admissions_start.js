import { HttpError } from './common.js';
import { sameHash } from './device_common.js';
import { address, body, json, sha256 } from './admissions_common.js';
import { countAttempt } from './student_account.js';
import { applicationFrom } from './admissions_form.js';

// Many phones share one address on mobile networks, so this is generous.
const ADDRESS_LIMIT = 20; // new applications per address per 15 minutes

const PHONE_LIMIT = 3; // new applications per phone per 15 minutes

export const UPLOAD_LIMIT = 30; // uploads per application per 15 minutes

export const STATUS_LIMIT = 20; // status checks per address per 15 minutes

const DAILY_LIMIT = 300; // new applications from everyone in a day

export const DRAFT_HOURS = 24;

export const DRAFTS_PER_RUN = 10;

export async function openIntakes(env, tools) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'intakes' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'admissionOpen' }, op: 'EQUAL', value: { booleanValue: true },
      },
    },
  });
  return rows.filter((i) => !i.uhpabVerified).map((i) => ({ id: i.id, label: i.label ?? i.id }));
}

export async function start(request, env, tools) {
  const form = applicationFrom(await body(request));
  await countAttempt(env, tools, `adm_ip_${await address(request)}`, ADDRESS_LIMIT);
  await countAttempt(env, tools, `adm_ph_${form.phone.slice(1)}`, PHONE_LIMIT);
  if (!(await openIntakes(env, tools)).some((i) => i.id === form.intake)) {
    throw new HttpError(409, 'That intake is not taking applications.');
  }
  const day = new Date().toISOString().slice(0, 10);
  if (await tools.increment(env, `claim_attempts/adm_day_${day}`, 'failures', 1) > DAILY_LIMIT) {
    throw new HttpError(429, 'Too many applications today. Try again tomorrow.');
  }
  const id = crypto.randomUUID().replaceAll('-', '');
  const token = `${crypto.randomUUID()}${crypto.randomUUID()}`.replaceAll('-', '');
  const now = new Date();
  await tools.writeDocument(env, `admission_applications/${id}`, {
    ...form,
    status: 'draft',
    tokenHash: await sha256(token),
    createdAt: now,
    // Only drafts have this; the clean-up looks for it.
    draftSince: now,
  });
  return json({ id, token }, 201);
}

export async function ownApplication(request, env, tools, id) {
  const record = await tools.read(env, `admission_applications/${id}`);
  const token = request.headers.get('X-Application-Token') || '';
  if (!record || !sameHash(await sha256(token), record.tokenHash)) {
    throw new HttpError(404, 'Application not found. Start again.');
  }
  return record;
}

export function mustBeDraft(record) {
  if (record.status !== 'draft') {
    throw new HttpError(409, 'This application has already been submitted.');
  }
}

export async function newReference(env, tools, id) {
  const year = new Date().getUTCFullYear();
  for (let i = 0; i < 5; i++) {
    const number = crypto.getRandomValues(new Uint32Array(1))[0] % 1000000;
    const reference = `CONFIGSCH-${year}-${String(number).padStart(6, '0')}`;
    if (await tools.createDocument(env, 'admission_references', reference, { applicationId: id })) {
      return reference;
    }
  }
  throw new HttpError(503, 'This service is unavailable. Try again.');
}
