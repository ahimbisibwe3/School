import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendSuggestion, suggestionRecipients, staffReply, canHandle, complainantAct,
} from '../src/suggestions.js';

export const req = (body, uid = 'stu') => new Request('https://w.example/x', {
  method: 'POST', headers: { Authorization: `Bearer ${uid}` }, body: JSON.stringify(body),
});

export const records = {
  'student_links/stu': { studentId: 's1', admissionNumber: 'A1', admissionKey: 'a1' },
  'students/s1': { name: 'Sam', status: 'active', programType: 'dne', year: 1, admissionNumber: 'A1' },
  'student_link_owners/a1': { ok: true },
  'subjects/sub1': { programType: 'dne', year: 1 },
  'subjects/sub2': { programType: 'dne', year: 2 },
  'staff/t1': { role: 'staffMember', roles: ['tutor'], status: 'active', name: 'Tia' },
  'staff/t2': { role: 'staffMember', roles: ['tutor'], status: 'active', name: 'Tom' },
  'staff/reg': { status: 'active', role: 'registrar', name: 'Reg' },
  'staff/asst': { status: 'active', role: 'staffMember', roles: ['registrarAssistant'] },
  'staff/dir': { status: 'active', role: 'director', name: 'Dir' },
  'staff/bur': { status: 'active', role: 'bursar', name: 'Bur' },
  'staff/prin': { status: 'active', role: 'principal', name: 'Prin' },
  'staff/dep': { status: 'active', role: 'deputyPrincipal', name: 'Dep' },
};

export function tools(extra = {}) {
  const docs = { ...records, ...extra };
  const created = [];
  const counters = {};
  return {
    created, docs,
    verifyIdTokenClaims: async (t) => (t.startsWith('guardian')
      ? { sub: t, guardianOf: 'a1', guardianOfId: 's1' } : { sub: t, email_verified: true }),
    read: async (_e, path) => docs[path] ?? null,
    query: async (_e, parent, q) => {
      const c = q.from[0].collectionId;
      if (c === 'staff') {
        return Object.entries(docs).filter(([k]) => k.startsWith('staff/'))
          .map(([k, v]) => ({ id: k.slice(6), ...v }));
      }
      if (c === 'tutor_assignments') {
        return [{ id: 'a', tutorId: 't1', subjectId: 'sub1' }, { id: 'b', tutorId: 't2', subjectId: 'sub2' }];
      }
      return [];
    },
    createDocument: async (_e, col, id, data) => { created.push({ col, id, data }); return true; },
    writeDocument: async (_e, path, data) => { docs[path] = data; },
    deleteDocument: async () => {},
    increment: async (_e, path) => { counters[path] = (counters[path] ?? 0) + 1; return counters[path]; },
    sendPush: async () => ({ sent: true, invalid: false }),
  };
}
