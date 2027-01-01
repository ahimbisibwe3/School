// Notices from custom-position staff (a chaplain, an askari, a matron...) to
// students: one class or one set (the Registrar and the Bursar also one
// student), typed or as an uploaded file. The sender never reads the students
// collection. Custom staff get programme, year and set from here and no
// names; the rules stay closed to them.
//
//   GET /student/notices/targets
//   POST /student/notices/names   {text}   names of students found in a text
//   PUT /student/notices/file/{requestId}/{name}   (upload first, then send)
//   POST /student/notices   with {scope}, see sendStaffNotice
//   POST /student/notices/one-student   with {scope: student}: the student
//        page's own endpoint. It refuses any other scope, whatever is sent.
//   GET /student/notices/{id}/file                 the student opens it

export { DAILY_LIMIT, noticeFileKey } from './staff_notices_common.js';
export { staffNoticeTargets, staffNoticeNames, uploadStaffNoticeFile } from './staff_notices_targets.js';
export { sendOneStudentNotice, sendStaffNotice } from './staff_notices_send.js';
export { studentNoticeFile, studentDocuments, staffNoticeFile } from './staff_notices_files.js';
