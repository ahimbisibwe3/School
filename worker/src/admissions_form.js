// Checks what an applicant typed. Returns the clean values or throws a 400
// naming the first thing to fix.

import { HttpError } from './common.js';

// The same names as ProgramType in the app.
export const PROGRAMMES = [
  'certificateMidwifery', 'certificateNursing',
  'diplomaDirectMidwifery', 'diplomaDirectNursing',
  'diplomaExtensionMidwifery', 'diplomaExtensionNursing',
];
export const CORE_SUBJECTS = ['Biology', 'Chemistry', 'Physics', 'Mathematics', 'English'];
const MIN_AGE = 15;
const MAX_AGE = 70;
// UNEB letters (lower secondary A-E, UACE A-F and O) and the older D1-F9.
const GRADE = /^([A-FO]|D[12]|C[3-6]|P[78]|F9)$/;

const bad = (message) => { throw new HttpError(400, message); };

function text(value, label, min, max) {
  const clean = typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : '';
  if (clean.length < min || clean.length > max || /[\u0000-\u001f]/.test(clean)) {
    bad(`Check the ${label}.`);
  }
  return clean;
}

// Ugandan numbers as 07XXXXXXXX or +256XXXXXXXXX, or another country's with
// its + code (a sponsor may live abroad). Stored with the + code.
export function phone(value, label = 'phone number') {
  const clean = typeof value === 'string' ? value.replace(/[\s()-]/g, '') : '';
  if (/^0[0-9]{9}$/.test(clean)) return `+256${clean.slice(1)}`;
  if (/^\+256[0-9]{9}$/.test(clean)) return clean;
  if (/^\+(?!256)[1-9][0-9]{7,14}$/.test(clean)) return clean;
  return bad(`Check the ${label}.`);
}

function dateOfBirth(value, now) {
  const match = typeof value === 'string' && /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  const date = match && new Date(`${value}T00:00:00Z`);
  // Rejects dates that do not exist, such as 30 February.
  if (!date || Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    bad('Choose your date of birth.');
  }
  const birthdayPassed = now.toISOString().slice(5, 10) >= value.slice(5);
  const age = now.getUTCFullYear() - date.getUTCFullYear() - (birthdayPassed ? 0 : 1);
  if (age < MIN_AGE || age > MAX_AGE) bad('Check your date of birth.');
  return value;
}

function programmes(value) {
  if (!Array.isArray(value) || value.length === 0 ||
      new Set(value).size !== value.length ||
      !value.every((p) => PROGRAMMES.includes(p))) {
    bad('Choose your programmes in order of preference.');
  }
  return value;
}

// [{subject, grade}]: the five core subjects and up to ten more.
function grades(value) {
  if (!Array.isArray(value) || value.length > CORE_SUBJECTS.length + 10) {
    bad('Enter your subject grades.');
  }
  const seen = new Set();
  const list = value.map((row) => {
    const subject = text(row?.subject, 'subject names', 2, 40);
    const grade = typeof row?.grade === 'string' ? row.grade.toUpperCase() : '';
    if (!GRADE.test(grade)) bad(`Choose a grade for ${subject}.`);
    if (seen.has(subject.toLowerCase())) bad(`${subject} is listed twice.`);
    seen.add(subject.toLowerCase());
    return { subject, grade };
  });
  for (const core of CORE_SUBJECTS) {
    if (!seen.has(core.toLowerCase())) bad(`Choose a grade for ${core}.`);
  }
  return list;
}

export function applicationFrom(body, now = new Date()) {
  const fullName = text(body.fullName, 'full name', 3, 200);
  if (!fullName.includes(' ')) bad('Enter your full names.');
  if (!['female', 'male'].includes(body.gender)) bad('Choose your gender.');
  const email = body.email ? text(body.email, 'email address', 5, 200) : '';
  if (email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) bad('Check the email address.');
  if (body.consent !== true) bad('Agree to the school keeping these details.');
  return {
    intake: text(body.intake, 'intake', 2, 20),
    programmes: programmes(body.programmes),
    fullName,
    gender: body.gender,
    dateOfBirth: dateOfBirth(body.dateOfBirth, now),
    phone: phone(body.phone),
    email,
    nationalId: body.nationalId
      ? text(body.nationalId, 'NIN or birth certificate number', 4, 40) : '',
    sponsorName: text(body.sponsorName, 'parent or guardian name', 2, 200),
    sponsorPhone: phone(body.sponsorPhone, 'parent or guardian phone number'),
    previousSchool: text(body.previousSchool, 'previous school', 2, 200),
    indexNumber: text(body.indexNumber, 'UNEB index number', 4, 30).toUpperCase(),
    grades: grades(body.grades),
  };
}
