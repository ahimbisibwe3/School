import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_BULK, assignPlacement, overlapProblem, placementKey, placementProblem,
  realDay, semesterWindows,
} from '../src/placements.js';

const env = { FIREBASE_PROJECT_ID: 'test-project' };
const calendar = {
  startsOn: '2026-08-03', endsOn: '2026-12-18',
  nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28',
};
const post = (body) => new Request('https://worker.example/placements/assign', {
  method: 'POST',
  headers: { Authorization: 'Bearer firebase-id-token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});
const PLACEMENT = {
  hospital: 'Masaka', activities: 'Ward rounds', experience: 'Maternity care',
  startDate: '2026-09-01', endDate: '2026-10-15',
};
const N1 = 'ADM-JULY26-CN-001';
const N2 = 'ADM-JULY26-CN-002';
const item = (n, id) => `student_placements/${placementKey(n)}/items/${id}`;

function toolsFor({ caller = { status: 'active', role: 'registrar', name: 'Annet', position: 'Registrar' }, docs = {} } = {}) {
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

describe('placement dates', () => {
  it('builds the two semester windows, only from complete dates', () => {
    assert.equal(semesterWindows(calendar).length, 2);
    assert.equal(semesterWindows({ startsOn: '2026-08-03', endsOn: '2026-12-18' }).length, 1);
    assert.equal(semesterWindows({}).length, 0);
    assert.equal(semesterWindows({ startsOn: '2026-12-18', endsOn: '2026-08-03' }).length, 0);
  });

  it('accepts a placement inside this semester or inside the next, edges included', () => {
    assert.equal(placementProblem('2026-08-03', '2026-12-18', calendar), null);
    assert.equal(placementProblem('2027-01-11', '2027-03-01', calendar), null);
  });

  it('refuses the end before the start, and dates that are not real', () => {
    assert.match(placementProblem('2026-10-15', '2026-09-01', calendar), /before the start/);
    assert.match(placementProblem('2026-02-30', '2026-09-01', calendar), /real/);
    assert.equal(realDay('2026-02-30'), false);
  });

  it('refuses a placement before, after or between the semesters', () => {
    assert.match(placementProblem('2026-07-01', '2026-09-01', calendar), /starts before the semester/);
    assert.match(placementProblem('2026-12-01', '2026-12-30', calendar), /ends after this semester \(ends 2026-12-18\)/);
    assert.match(placementProblem('2026-12-20', '2027-01-05', calendar), /between two semesters/);
    assert.match(placementProblem('2027-12-01', '2027-12-10', calendar), /starts after/);
    assert.match(placementProblem('2027-05-01', '2027-06-30', calendar), /ends after the next semester/);
  });

  it('needs the semester dates to be set', () => {
    assert.match(placementProblem('2026-09-01', '2026-10-01', {}), /Set the semester dates/);
  });

  it('finds an overlap with another placement, not with itself', () => {
    const others = [{ id: 'a', hospital: 'Mbarara', startDate: '2026-09-10', endDate: '2026-09-30' }];
    assert.match(overlapProblem(others, 'b', '2026-09-01', '2026-09-10'), /Mbarara/);
    assert.equal(overlapProblem(others, 'b', '2026-10-01', '2026-10-15'), null);
    assert.equal(overlapProblem(others, 'a', '2026-09-10', '2026-09-30'), null);
    assert.equal(overlapProblem([], 'b', '2026-09-01', '2026-09-10'), null);
  });

  it('keys the document like the app does', () => {
    assert.equal(placementKey('ADM-JULY26-CN-001'), 'N_ADM-JULY26-CN-001');
    assert.equal(placementKey('KSM/2021/001'), 'KSM_2021_001');
  });
});

describe('placing many students', () => {
  const body = (ids, extra = {}) => ({ requestId: 'request-0123456789', studentIds: ids, placement: PLACEMENT, ...extra });

  it('places each student, tells each one, and skips who cannot be placed', async () => {
    const tools = toolsFor();
    const out = await (await assignPlacement(post(body(['stu-0001', 'stu-0002', 'stu-0003', 'gone-0001'])), env, tools)).json();
    assert.deepEqual(out.placed, ['stu-0001', 'stu-0002']);
    assert.deepEqual(out.skipped.map((s) => s.studentId), ['stu-0003', 'gone-0001']);
    const saved = tools.store[item(N1, 'pl_request-0123456789')];
    assert.equal(saved.hospital, 'Masaka');
    assert.equal(saved.admissionNumber, N1);
    assert.equal(saved.updatedBy, 'reg-1');
    assert.equal(saved.startDate, '2026-09-01');
    const notices = tools.created.filter((c) => c.collection === 'student_notices');
    assert.equal(notices.length, 2);
    assert.deepEqual(notices[0].data.audience, ['s_stu-0001']);
    assert.equal(notices[0].data.eventDate, '2026-09-01');
    assert.match(notices[0].data.body, /You are placed at Masaka/);
    assert.equal(tools.pushes.length, 2);
    assert.deepEqual(tools.pushes[0].target, { topic: 'school_s_stu-0001' });
  });

  it('skips a student the placement would overlap, and places the rest', async () => {
    const clash = { admissionNumber: N2, hospital: 'Mbarara', activities: 'a', experience: 'b', startDate: '2026-10-01', endDate: '2026-10-20' };
    const tools = toolsFor({ docs: { [item(N2, 'older-0001')]: clash } });
    const out = await (await assignPlacement(post(body(['stu-0001', 'stu-0002'])), env, tools)).json();
    assert.deepEqual(out.placed, ['stu-0001']);
    assert.match(out.skipped[0].reason, /overlaps/);
    assert.equal(tools.store[item(N2, 'pl_request-0123456789')], undefined);
    assert.equal(tools.created.filter((c) => c.collection === 'student_notices').length, 1);
  });

  it('refuses dates outside the semesters for everyone at once', async () => {
    const tools = toolsFor();
    await assert.rejects(
      assignPlacement(post(body(['stu-0001'], { placement: { ...PLACEMENT, startDate: '2026-06-01' } })), env, tools),
      (e) => e.status === 400 && /starts before the semester/.test(e.message),
    );
    assert.equal(tools.created.length, 0);
    assert.equal(tools.store[item(N1, 'pl_request-0123456789')], undefined);
  });

  it('is safe to send again: the same request writes the same placement', async () => {
    const tools = toolsFor();
    await assignPlacement(post(body(['stu-0001'])), env, tools);
    const again = await (await assignPlacement(post(body(['stu-0001'])), env, tools)).json();
    assert.deepEqual(again.placed, ['stu-0001']);
    const items = Object.keys(tools.store).filter((p) => p.startsWith(`student_placements/${placementKey(N1)}/items/`));
    assert.equal(items.length, 1);
  });

  it('takes no more than the limit, and no repeated student', async () => {
    const tools = toolsFor();
    const ids = Array.from({ length: MAX_BULK + 1 }, (_, i) => `stu-${1000 + i}`);
    await assert.rejects(assignPlacement(post(body(ids)), env, tools), (e) => e.status === 400);
    await assert.rejects(assignPlacement(post(body(['stu-0001', 'stu-0001'])), env, tools), (e) => e.status === 400);
  });

  it('needs the hospital, the activities and the experience', async () => {
    const tools = toolsFor();
    await assert.rejects(
      assignPlacement(post(body(['stu-0001'], { placement: { ...PLACEMENT, hospital: '' } })), env, tools),
      (e) => e.status === 400,
    );
  });

  it('is for the Registrar, or an assistant while Auto-verify is on', async () => {
    const bursar = toolsFor({ caller: { status: 'active', role: 'bursar', name: 'B' } });
    await assert.rejects(assignPlacement(post(body(['stu-0001'])), env, bursar), (e) => e.status === 403);
    const assistant = { status: 'active', role: 'staffMember', roles: ['registrarAssistant'], name: 'Brian' };
    const on = toolsFor({ caller: assistant });
    assert.equal((await assignPlacement(post(body(['stu-0001'])), env, on)).status, 200);
    const off = toolsFor({ caller: assistant, docs: { 'settings/autoVerify': { registrar: false } } });
    await assert.rejects(assignPlacement(post(body(['stu-0001'])), env, off), (e) => e.status === 403);
  });
});
