import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { askQuestion, DAILY_QUESTIONS, questionPhoto } from '../src/questions.js';

export const env = { FIREBASE_PROJECT_ID: 'test-project' };

export const later = () => Math.floor(Date.now() / 1000) + 600;

export function world() {
  const store = new Map(Object.entries({
    'student_links/s-uid': { studentId: 's1', admissionNumber: 'ABC/1', admissionKey: 'ABC_1' },
    'students/s1': { name: 'Mary Banda', status: 'active', programType: 'nursing' },
    'subjects/anat': { name: 'Anatomy', programType: 'nursing' },
    'subjects/other': { name: 'Midwifery', programType: 'midwifery' },
    'content_items/f1': { subjectId: 'anat', fileName: 'bones.pdf', topic: 'Bones', isArchived: false },
    'content_items/old': { subjectId: 'anat', fileName: 'old.pdf', isArchived: true },
    'content_items/f2': { subjectId: 'other', fileName: 'x.pdf', isArchived: false },
    'staff/t1': { role: 'staffMember', roles: ['tutor'], status: 'active' },
    'staff/t2': { role: 'staffMember', roles: ['tutor'], status: 'active' },
    'tutor_assignments/t1_anat': { tutorId: 't1', subjectId: 'anat' },
    'tutor_assignments/t2_anat': { tutorId: 't2', subjectId: 'anat', topics: ['Blood'] },
    'student_profiles/ABC_1': { photo: new Uint8Array([1, 2, 3]) },
  }));
  const state = { claims: { sub: 's-uid', email_verified: true, pinUntil: later() } };
  const pushed = [];
  const tools = {
    verifyIdTokenClaims: async () => state.claims,
    read: async (_e, path) => store.get(path) ?? null,
    createDocument: async (_e, c, id, data) => { store.set(`${c}/${id}`, data); return true; },
    deleteDocument: async (_e, path) => { store.delete(path); },
    increment: async (_e, path, field, by) => {
      const next = (store.get(path)?.[field] || 0) + by;
      store.set(path, { [field]: next });
      return next;
    },
    query: async (_e, parent, q) => {
      if (parent) return [{ id: 'd', token: `token-of${parent}` }];
      const { field, value } = q.where.fieldFilter;
      return [...store.entries()]
        .filter(([p, d]) => p.startsWith(`${q.from[0].collectionId}/`)
          && d[field.fieldPath] === value.stringValue)
        .map(([p, d]) => ({ id: p.split('/')[1], ...d }));
    },
    sendPush: async (_e, token, notice) => { pushed.push({ token, notice }); return {}; },
  };
  const questions = () => [...store.entries()]
    .filter(([p]) => p.startsWith('student_questions/'));
  return { store, state, tools, pushed, questions };
}

export const request = (body) => new Request('https://worker.example/questions', {
  method: body ? 'POST' : 'GET',
  headers: { Authorization: 'Bearer token' },
  body: body && JSON.stringify(body),
});

export const ask = (w, body = { itemId: 'f1', text: ' Why? ' }) =>
  askQuestion(request(body), env, w.tools);

export const fails = (promise, status) => assert.rejects(promise, (e) => e.status === status);
