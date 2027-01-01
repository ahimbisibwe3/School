import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_BULK, assignPlacement, overlapProblem, placementKey, placementProblem,
  realDay, semesterWindows,
} from '../src/placements.js';

export const env = { FIREBASE_PROJECT_ID: 'test-project' };

export const calendar = {
  startsOn: '2026-08-03', endsOn: '2026-12-18',
  nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28',
};

export const post = (body) => new Request('https://worker.example/placements/assign', {
  method: 'POST',
  headers: { Authorization: 'Bearer firebase-id-token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

export const PLACEMENT = {
  hospital: 'Masaka', activities: 'Ward rounds', experience: 'Maternity care',
  startDate: '2026-09-01', endDate: '2026-10-15',
};

export const N1 = 'ADM-JULY26-CN-001';

export const N2 = 'ADM-JULY26-CN-002';

export const item = (n, id) => `student_placements/${placementKey(n)}/items/${id}`;

export function toolsFor({ caller = { status: 'active', role: 'registrar', name: 'Annet', position: 'Registrar' }, docs = {} } = {}) {
  const store = {
    'staff/reg-1': caller,
    'settings/semester': calendar,
    'students/stu-0001': { status: 'active', name: 'Zainab Nakato', admissionNumber: N1 },
    'students/stu-0002': { status: 'active', name: 'Mary Akello', admissionNumber: N2 },
    'students/stu-0003': { status: 'archived', name: 'Old Student', admissionNumber: 'ADM-JULY26-CN-003' },
    ...docs,
  };
  const created = [];
  const pushes = [];
  return {
    store, created, pushes,
    verifyIdToken: async () => 'reg-1',
    read: async (_e, path) => store[path] ?? null,
    query: async (_e, parent) => {
      const prefix = `${parent.replace(/^\//, '')}/items/`;
      return Object.entries(store)
        .filter(([path]) => path.startsWith(prefix))
        .map(([path, data]) => ({ id: path.split('/').pop(), ...data }));
    },
    writeDocument: async (_e, path, data) => { store[path] = data; },
    createDocument: async (_e, collection, id, data) => { created.push({ collection, id, data }); return true; },
    sendPush: async (_e, target, payload) => { pushes.push({ target, payload }); return { sent: true }; },
  };
}
