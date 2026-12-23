// The single-use link to the admission form (name, admission number,
// activation code, contacts). The Registrar sends it by SMS; the student opens
// it once, within the code's 24 hours.
//
//   GET  /f                 the page (see form_page.js). The token stays in the
//                           URL's #fragment, so it never reaches server logs.
//   POST /form/redeem {token}  public, once -> {name, admissionNumber, code,
//                           expiresAt, email, phone}
//
// Collections (this Worker only):
//   admission_form_links/{id}       sealed details, expiresAt. id = keyed hash
//                                   of the token, so the token is not stored
//   admission_form_latest/{key}     id of the student's newest link
//   admission_form_redeemed/{id}    makes "once" hold even for two taps at once

import { HttpError } from './common.js';
import { jsonBody } from './device_common.js';
import { hmac, json } from './student_account.js';
import { seal, unseal } from './form_seal.js';

const GONE = 'This link has expired or was already used. Ask the Registrar for a new one.';

const token = () =>
  btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(24))))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

export async function dropLink(env, tools, key) {
  const latest = await tools.read(env, `admission_form_latest/${key}`);
  if (latest?.id) await tools.deleteDocument(env, `admission_form_links/${latest.id}`);
  await tools.deleteDocument(env, `admission_form_latest/${key}`);
}

// Returns the URL to send. A newer link replaces the older one.
export async function createFormLink(env, tools, { key, details, expiresAt, origin }) {
  await dropLink(env, tools, key);
  const secret = token();
  const id = await hmac(env, 'form-link', secret);
  await tools.writeDocument(env, `admission_form_links/${id}`, {
    admissionKey: key, sealed: await seal(env, details), expiresAt, issuedAt: new Date(),
  });
  await tools.writeDocument(env, `admission_form_latest/${key}`, { id });
  return `${origin}/f#${secret}`;
}

export async function redeemForm(request, env, tools) {
  const body = await jsonBody(request);
  const secret = typeof body.token === 'string' ? body.token : '';
  if (secret.length < 20 || secret.length > 80) throw new HttpError(410, GONE);
  const id = await hmac(env, 'form-link', secret);
  const link = await tools.read(env, `admission_form_links/${id}`);
  if (!link || new Date(link.expiresAt).getTime() <= Date.now()) throw new HttpError(410, GONE);
  // Only the first of two simultaneous opens gets past this.
  if (!(await tools.createDocument(env, 'admission_form_redeemed', id, { at: new Date() }))) {
    throw new HttpError(410, GONE);
  }
  const details = await unseal(env, link.sealed);
  await tools.deleteDocument(env, `admission_form_links/${id}`);
  await tools.deleteDocument(env, `admission_form_latest/${link.admissionKey}`);
  return new Response(JSON.stringify({ ...details, expiresAt: link.expiresAt }), {
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}
