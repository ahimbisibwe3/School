// Routes for applicants, and for the payment details and offer template.

import { HttpError } from './common.js';
import { address, body, json } from './admissions_common.js';
import {
  paymentDetails,
  payments,
  savePaymentDetails,
  sendPayment,
} from './admissions_payment.js';
import { countAttempt } from './student_account.js';
import {
  offerTemplate,
  registerApplicantDevice,
  saveOfferTemplate,
} from './admissions_decision.js';
import { STATUS_LIMIT, openIntakes } from './admissions_start.js';
import { findByReference } from './admissions_submit.js';
import { myPhoto, resendProof, status } from './admissions_status.js';

export function publicRoute(request, env, pathname, tools) {
  const only = (method) => {
    if (request.method !== method) throw new HttpError(405, 'Method not allowed.');
  };
  if (pathname === '/admissions/intakes') {
    only('GET');
    return openIntakes(env, tools).then((intakes) => json({ intakes }));
  }
  if (pathname === '/admissions/photo') {
    only('POST');
    return myPhoto(request, env, tools);
  }
  if (pathname === '/admissions/status') {
    only('POST');
    return status(request, env, tools);
  }
  if (pathname === '/admissions/payment-details') {
    if (request.method === 'GET') return paymentDetails(env, tools);
    only('PUT');
    return savePaymentDetails(request, env, tools);
  }
  if (pathname === '/admissions/payment') {
    only('POST');
    return sendGivenPayment(request, env, tools);
  }
  if (pathname === '/admissions/payment-proof') {
    only('PUT');
    return resendProof(request, env, tools);
  }
  if (pathname === '/admissions/payments') {
    only('GET');
    return payments(request, env, tools);
  }
  if (pathname === '/admissions/device') {
    only('POST');
    return registerGivenDevice(request, env, tools);
  }
  if (pathname === '/admissions/offer-template') {
    if (request.method === 'GET') return offerTemplate(request, env, tools);
    only('PUT');
    return saveOfferTemplate(request, env, tools);
  }
}

async function sendGivenPayment(request, env, tools) {
  const given = await body(request);
  await countAttempt(env, tools, `adm_st_${await address(request)}`, STATUS_LIMIT);
  return sendPayment(env, tools, await findByReference(env, tools, given), given);
}

async function registerGivenDevice(request, env, tools) {
  const given = await body(request);
  await countAttempt(env, tools, `adm_st_${await address(request)}`, STATUS_LIMIT);
  return registerApplicantDevice(env, tools, await findByReference(env, tools, given), given);
}
