// Applying for admission from the Public Space. Applicants have no account:
// starting an application returns a secret token that alone can change that
// draft. Submitting gives a reference number and tells the Registrar. Nothing
// here creates a student record.
//
//   GET    /admissions/intakes                           intakes taking applications
//   POST   /admissions/applications                      form -> {id, token}
//   PUT    /admissions/applications/{id}/photo?name=     (X-Application-Token)
//   POST   /admissions/applications/{id}/documents?name= (X-Application-Token)
//   DELETE /admissions/applications/{id}/documents/{f}   (X-Application-Token)
//   POST   /admissions/applications/{id}/decision       {stage, reason}  Registrar's office
//   PUT    /admissions/applications/{id}/proof?name=     (X-Application-Token)
//                                       the screenshot of the payment message
//   PUT    /admissions/payment-proof?name=  after submitting: new screenshot,
//                          with X-Application-Reference and X-Application-Phone
//   GET    /admissions/applications/{id}/proof           Bursar's and Registrar's offices
//   POST   /admissions/applications/{id}/submit          (X-Application-Token)
//   POST   /admissions/status            {reference, phone} -> {status, ...}
//   POST   /admissions/photo             {reference, phone} -> the applicant's own photo
//   POST   /admissions/applications/{id}/admitted {admissionNumber}  Registrar's office
//   Payment endpoints: see admissions_payment.js.
//   GET    /admissions/applications                      Registrar and assistants
//   GET    /admissions/applications/{id}/files           Registrar and assistants
//   GET    /admissions/applications/{id}/files/{f}       Registrar and assistants
//
// Collections, written and read by this Worker only (default-deny blocks apps):
//   admission_applications/{id}
//   admission_submissions/{id}       one submission per application
//   admission_references/{reference} keeps reference numbers unique
//
// Submitting carries the applicant's payment claim; only staff confirm it.

import { publicRoute } from './admissions_routes_public.js';
import { staffRoute } from './admissions_routes_staff.js';
import { applicationRoute } from './admissions_routes_application.js';

export async function admissions(request, env, pathname, tools) {
  return publicRoute(request, env, pathname, tools) ??
    staffRoute(request, env, pathname, tools) ??
    applicationRoute(request, env, pathname, tools);
}

export { DRAFT_HOURS } from './admissions_start.js';
export { cleanDraftApplications } from './admissions_status.js';
