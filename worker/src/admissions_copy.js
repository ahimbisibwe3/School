import { isDocument, listFiles } from './admissions_files.js';

/** What the applicant typed, for their own PDF copy. Only given to someone who
 *  knows the reference number and the phone number on the application. */
export async function applicantCopy(env, id, record) {
  const files = await listFiles(env, id);
  return {
    fullName: record.fullName,
    gender: record.gender,
    dateOfBirth: record.dateOfBirth,
    phone: record.phone,
    email: record.email,
    sponsorName: record.sponsorName,
    sponsorPhone: record.sponsorPhone,
    previousSchool: record.previousSchool,
    indexNumber: record.indexNumber,
    grades: record.grades,
    documents: files.filter(isDocument).length,
    method: record.payment?.method ?? 'school',
    transactionId: record.payment?.transactionId ?? '',
  };
}
