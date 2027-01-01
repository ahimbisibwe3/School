// One application's photo, documents, proof and submit routes.

import { HttpError } from './common.js';
import { json, requireAdmissionsStaff } from './admissions_common.js';
import { proofFile } from './admissions_payment.js';
import { countAttempt } from './student_account.js';
import { listFiles, removeFile, sendFile, storeFile } from './admissions_files.js';
import { UPLOAD_LIMIT, mustBeDraft, ownApplication } from './admissions_start.js';
import { submit } from './admissions_submit.js';

export async function applicationRoute(request, env, pathname, tools) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  const match = pathname.match(
    /^\/admissions\/applications\/([a-f0-9]{32})\/(photo|documents|submit|files|proof)(?:\/(photo|payment|doc-[a-f0-9-]{36}\.[a-z]{3,4}))?$/);
  if (!match) throw new HttpError(404, 'Not found.');
  const [, id, part, file] = match;

  if (part === 'files') {
    only('GET');
    await requireAdmissionsStaff(request, env, tools);
    return file ? sendFile(env, id, file) : json({ files: await listFiles(env, id) });
  }
  if (part === 'proof' && !file) {
    if (request.method === 'GET') return proofFile(request, env, tools, id);
    only('PUT');
    mustBeDraft(await ownApplication(request, env, tools, id));
    await countAttempt(env, tools, `adm_up_${id}`, UPLOAD_LIMIT);
    return json(await storeFile(request, env, id, 'payment'), 201);
  }
  if (part === 'submit' && !file) {
    only('POST');
    return submit(request, env, tools, id);
  }
  if (part === 'documents' && file && file !== 'photo' && file !== 'payment') {
    only('DELETE');
    mustBeDraft(await ownApplication(request, env, tools, id));
    await removeFile(env, id, file);
    return new Response(null, { status: 204 });
  }
  if ((part === 'photo' || part === 'documents') && !file) {
    only(part === 'photo' ? 'PUT' : 'POST');
    mustBeDraft(await ownApplication(request, env, tools, id));
    await countAttempt(env, tools, `adm_up_${id}`, UPLOAD_LIMIT);
    return json(await storeFile(request, env, id, part === 'photo' ? 'photo' : 'document'), 201);
  }
  throw new HttpError(404, 'Not found.');
}
