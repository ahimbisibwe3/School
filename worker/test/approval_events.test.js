import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { approvalEvent } from '../src/approval_events.js';

const post = (body) => new Request('https://worker.example/x', {
  method: 'POST',
  headers: { Authorization: 'Bearer t' },
  body: JSON.stringify(body),
});

function tools(uid, records) {
  const writes = [];
  return {
    writes,
    verifyIdToken: async () => uid,
    read: async (_e, path) => records[path] ?? null,
    query: async (_e, parent) => parent ? [{ id: 'd', token: 't' }] : [
      { id: 'reg', role: 'registrar', status: 'active' },
      { id: 'prin', role: 'principal', status: 'active' },
      { id: 'dep', role: 'deputyPrincipal', status: 'active' },
    ],
    createDocument: async (_e, _c, id, data) => {
      if (writes.some((w) => w.id === id)) return false;
      writes.push({ id, data });
      return true;
    },
    deleteDocument: async () => {},
    sendPush: async () => ({ sent: true, invalid: false }),
  };
}

const action = { senior: 'registrar', status: 'pending', requestedBy: 'a', summary: 'S' };

describe('approval events', () => {
  it('tells only the senior', async () => {
    const t = tools('a', { 'pending_actions/p': action });
    await approvalEvent(post({ event: 'requested', id: 'p' }), {}, t);
    assert.deepEqual(t.writes.map((w) => w.data.toUid), ['reg']);
  });

  it('tells the requester the decision, once', async () => {
    const t = tools('reg', {
      'pending_actions/p': { ...action, status: 'approved', decidedBy: 'reg' },
    });
    await approvalEvent(post({ event: 'decided', id: 'p' }), {}, t);
    await approvalEvent(post({ event: 'decided', id: 'p' }), {}, t);
    assert.deepEqual(t.writes.map((w) => w.data.toUid), ['a']);
  });

  it('refuses a caller who did not make the request', async () => {
    const t = tools('other', { 'pending_actions/p': action });
    await assert.rejects(approvalEvent(post({ event: 'requested', id: 'p' }), {}, t));
    assert.equal(t.writes.length, 0);
  });

  it('tells the Principal and Deputy about an application', async () => {
    const t = tools('u', {
      'staff_applications/u': { status: 'pending', verified: true, name: 'N' },
    });
    await approvalEvent(post({ event: 'application', id: 'u' }), {}, t);
    assert.deepEqual(t.writes.map((w) => w.data.toUid), ['prin', 'dep']);
  });

  it('tells the Registrar about a new discipline report, not its author', async () => {
    const report = { reportedBy: 'u', state: 'pending', reportedByName: 'N', studentName: 'S' };
    const t = tools('u', { 'discipline_reports/r': report });
    await approvalEvent(post({ event: 'discipline_report', id: 'r' }), {}, t);
    assert.deepEqual(t.writes.map((w) => w.data.toUid), ['reg']);
    assert.equal(t.writes[0].data.ref.type, 'discipline_report');
    const other = tools('x', { 'discipline_reports/r': report });
    await assert.rejects(approvalEvent(post({ event: 'discipline_report', id: 'r' }), {}, other));
  });
});
