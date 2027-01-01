import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_BULK, assignPlacement, overlapProblem, placementKey, placementProblem,
  realDay, semesterWindows,
} from '../src/placements.js';
import { env, calendar, post, PLACEMENT, N1, N2, item, toolsFor } from './_placements_shared.js';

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
