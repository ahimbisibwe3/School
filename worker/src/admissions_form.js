// Checks what an applicant typed. Returns the clean values or throws a 400
// naming the first thing to fix.

import { GRADE, bad, dateOfBirth, phone, text } from './admissions_form_fields.js';
export { phone } from './admissions_form_fields.js';

// The same names as ProgramType in the app.
export const PROGRAMMES = [
  'certificateMidwifery', 'certificateNursing',
  'diplomaDirectMidwifery', 'diplomaDirectNursing',
  'diplomaExtensionMidwifery', 'diplomaExtensionNursing',
];

export const CORE_SUBJECTS = ['Biology', 'Chemistry', 'Physics', 'Mathematics', 'English'];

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
