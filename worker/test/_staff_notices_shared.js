import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendStaffNotice, sendOneStudentNotice, staffNoticeTargets, staffNoticeNames, studentNoticeFile, studentDocuments, staffNoticeFile,
} from '../src/staff_notices.js';
import { studentNotices } from '../src/student_notices.js';
import { scopeAudience } from '../src/student_notice_audience.js';

export const post = (body) => new Request('https://worker.example/x', {
  method: 'POST', headers: { Authorization: 'Bearer t' }, body: JSON.stringify(body),
});

export const get = () => new Request('https://worker.example/x', {
  headers: { Authorization: 'Bearer t' },
});

export const ID = 'abcdefghijklmnop';

export const classScope = { kind: 'class', programme: 'certificateNursing', year: 2 };

export const students = {
  a: { name: 'Ann', programType: 'certificateNursing', year: 2, setNumber: 15, status: 'active' },
  b: { name: 'Bea', programType: 'certificateNursing', year: 1, setNumber: 16, status: 'active' },
  c: { name: 'Cy', programType: 'certificateNursing', year: 2, status: 'dropped' },
};

export function tools({ role = 'staffMember', status = 'active', stored = [], notice, used } = {}) {
  const calls = { topics: [], created: [] };
  return {
    calls,
    verifyIdTokenClaims: async () => ({ sub: 'u' }),
    read: async (_e, path) => ({
      'staff/u': { status, role, name: 'Rev. Sam', position: 'Chaplain' },
      'student_links/u': { studentId: 'a', admissionNumber: '1', admissionKey: 'N_1' },
      'students/a': students.a,
      'students/c': students.c,
      [`student_notices/${ID}`]: notice,
    })[path] ?? (path.startsWith('staff_notice_daily/') && used != null ? { count: used } : null),
    writeDocument: async (_e, path, doc) => { calls.counter = { path, doc }; },
    query: async () => Object.entries(students).map(([id, s]) => ({ id, ...s })),
    createDocument: async (_e, col, id, doc) => { calls.created.push({ col, id, doc }); return true; },
    sendPush: async (_e, to) => { calls.topics.push(to.topic); return { sent: true }; },
    _bucket: {
      head: async (key) => (stored.includes(key)
        ? { customMetadata: { uploadedBy: 'u' } } : null),
    },
  };
}
