import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendSuggestion, suggestionRecipients, staffReply, canHandle,
} from '../src/suggestions.js';

const req = (body, uid = 'stu') => new Request('https://w.example/x', {
  method: 'POST', headers: { Authorization: `Bearer ${uid}` }, body: JSON.stringify(body),
});

const records = {
  'student_links/stu': { studentId: 's1', admissionNumber: 'A1', admissionKey: 'a1' },
  'students/s1': { name: 'Sam', status: 'active', programType: 'dne', year: 1, admissionNumber: 'A1' },
  'student_link_owners/a1': { ok: true },
  'subjects/sub1': { programType: 'dne', year: 1 },
  'subjects/sub2': { programType: 'dne', year: 2 },
  'tutors/t1': { status: 'active', name: 'Tia' },
  'tutors/t2': { status: 'active', name: 'Tom' },
  'staff/reg': { status: 'active', role: 'registrar', name: 'Reg' },
  'staff/asst': { status: 'active', role: 'staffMember', roles: ['registrarAssistant'] },
  'staff/dir': { status: 'active', role: 'director', name: 'Dir' },
  'staff/bur': { status: 'active', role: 'bursar', name: 'Bur' },
  'staff/prin': { status: 'active', role: 'principal', name: 'Prin' },
  'staff/dep': { status: 'active', role: 'deputyPrincipal', name: 'Dep' },
};

function tools(extra = {}) {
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

describe('suggestion box', () => {
  it('offers only the Registrar, Principal, Deputy and tutors of the class', async () => {
    const res = await suggestionRecipients(req({}), {}, tools());
    const list = (await res.json()).recipients.map((r) => r.uid).sort();
    assert.deepEqual(list, ['dep', 'prin', 'reg', 't1']);
  });

  it('refuses a Director, the Bursar and a tutor of another class', async () => {
    for (const toUid of ['dir', 'bur', 't2', 'asst']) {
      const t = tools();
      await assert.rejects(
        sendSuggestion(req({ toUid, subject: 'S', body: 'B' }), {}, t));
      assert.equal(t.created.length, 0);
    }
  });

  it('saves a suggestion and alerts the Registrar and an assistant', async () => {
    const t = tools();
    await sendSuggestion(req({ toUid: 'reg', subject: 'S', body: 'B' }), {}, t);
    const s = t.created.find((c) => c.col === 'suggestions');
    assert.equal(s.data.toRole, 'registrar');
    const notices = t.created.filter((c) => c.col === 'notices').map((c) => c.data.toUid).sort();
    assert.deepEqual(notices, ['asst', 'reg']);
    assert.ok(t.created.filter((c) => c.col === 'notices').every((c) => c.data.sensitive));
  });

  it('stops at three a day', async () => {
    const t = tools();
    for (let i = 0; i < 3; i++) {
      await sendSuggestion(req({ toUid: 't1', subject: 'S', body: 'B' }), {}, t);
    }
    await assert.rejects(sendSuggestion(req({ toUid: 't1', subject: 'S', body: 'B' }), {}, t));
  });

  it('lets a parent write for their own child', async () => {
    const t = tools();
    await sendSuggestion(req({ toUid: 'prin', subject: 'S', body: 'B' }, 'guardian1'), {}, t);
    assert.equal(t.created.find((c) => c.col === 'suggestions').data.fromKind, 'guardian');
  });

  it('lets only the chosen recipient, or an assistant under auto-verify, answer', async () => {
    const t = tools();
    const s = { toUid: 'reg', toRole: 'registrar' };
    assert.equal(await canHandle({}, t, 'reg', s), true);
    assert.equal(await canHandle({}, t, 'asst', s), true);
    assert.equal(await canHandle({}, tools({ 'settings/autoVerify': { registrar: false } }), 'asst', s), false);
    assert.equal(await canHandle({}, t, 'dir', s), false);
    assert.equal(await canHandle({}, t, 'bur', s), false);
    const p = { toUid: 'prin', toRole: 'principal' };
    assert.equal(await canHandle({}, t, 'dep', p), false);
    assert.equal(await canHandle({}, t, 'prin', p), true);
    assert.equal(await canHandle({}, t, 't1', { toUid: 't1', toRole: 'tutor' }), true);
    assert.equal(await canHandle({}, t, 't2', { toUid: 't1', toRole: 'tutor' }), false);
  });

  it('a reply is saved and the push carries no text', async () => {
    const pushes = [];
    const t = tools({ 'suggestions/abc': { fromUid: 'stu', toUid: 't1', toRole: 'tutor', status: 'open' } });
    t.query = async (_e, parent) => (parent.startsWith('/notification_devices') ? [{ id: 'd', token: 'tok' }] : []);
    t.sendPush = async (_e, _tok, notice) => { pushes.push(notice); return { sent: true }; };
    await staffReply(req({ body: 'Thanks, we will look.' }, 't1'), {}, t, 'abc');
    assert.equal(t.created.find((c) => c.col === 'suggestions/abc/replies').data.fromKind, 'staff');
    assert.equal(pushes.length, 1);
    assert.equal(pushes[0].sensitive, true);
    assert.equal(pushes[0].body, '');
  });
});
