import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';

export const form = (changes = {}) => ({
  intake: 'JULY27',
  programmes: ['certificateNursing', 'diplomaDirectNursing'],
  fullName: 'Test Applicant',
  gender: 'female',
  dateOfBirth: '2005-03-14',
  phone: '0700 000001',
  sponsorName: 'Test Sponsor',
  sponsorPhone: '+256700000002',
  previousSchool: 'Test School',
  indexNumber: 'u0000/001',
  grades: ['Biology', 'Chemistry', 'Physics', 'Mathematics', 'English']
    .map((subject) => ({ subject, grade: 'B' })),
  consent: true,
  ...changes,
});

export const letter = {
  semester: 'Semester 1, July 2027',
  className: 'Year 1 Direct Nursing',
  startDate: '2027-08-02',
  subjects: ['Anatomy', 'Nursing fundamentals'],
  requirements: 'Bring two passport photos and a mattress.',
  schoolInfo: 'Reporting time is 8am.',
};

/**
 * Gives a submitted application a letter ready to send: an auto-confirm class
 * and a letter awaiting review. Admission is only possible through the letter
 * stages, so tests of other things use this to get past that gate.
 */
export function clearLetter(w, app) {
  const row = w.store.get(`admission_applications/${app.id}`);
  if (!row || row.letter) return;
  w.store.set('class_tuition/nursing_Y1S1', {
    tuition: 1500000,
    lines: [{ name: 'Tuition', amount: 1500000 }],
    requirements: [{ id: 'r1', name: 'Passport photos', quantity: '2' }],
    autoConfirm: true,
  });
  const { requirements, ...rest } = letter;
  row.letter = { ...rest, status: 'awaiting_review', track: 'nursing' };
}

export const JPG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1]);

export const PDF = new Uint8Array([0x25, 0x50, 0x44, 0x46, 1]);

export const PNG = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 1]);

export const fails = (status) => (error) => error.status === status;

export async function draft(w) {
  return (await w.call('POST', '/admissions/applications', { json: form() })).json();
}

export async function attach(w, { id, token }) {
  const base = `/admissions/applications/${id}`;
  await w.call('PUT', `${base}/photo?name=me.jpg`, { bytes: JPG, token });
  await w.call('PUT', `${base}/proof?name=payment.png`, { bytes: PNG, token });
  return (await w.call('POST', `${base}/documents?name=uce.pdf`, { bytes: PDF, token })).json();
}

export const submit = (w, { id, token }, payment = { method: 'school' }) =>
  w.call('POST', `/admissions/applications/${id}/submit`, { token, json: { payment } });

export const momo = (changes = {}) =>
  ({ method: 'mtn', payerPhone: '0700000003', transactionId: 'tx 1234567', ...changes });

export async function paidClaim(w, payment = momo()) {
  const app = await draft(w);
  await attach(w, app);
  const { reference } = await (await submit(w, app, payment)).json();
  return { ...app, reference };
}

export const decide = (w, app, json, staff = 'bur') =>
  w.call('POST', `/admissions/applications/${app.id}/payment`, { json, staff });

export const statusOf = async (w, app) => (await w.call('POST', '/admissions/status',
  { json: { reference: app.reference, phone: '0700000001' } })).json();
