import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendStaffNotice, staffNoticeTargets, studentNoticeFile, studentDocuments,
} from '../src/staff_notices.js';
import { studentNotices } from '../src/student_notices.js';
import { scopeAudience } from '../src/student_notice_audience.js';

const post = (body) => new Request('https://worker.example/x', {
  method: 'POST', headers: { Authorization: 'Bearer t' }, body: JSON.stringify(body),
});
const get = () => new Request('https://worker.example/x', {
  headers: { Authorization: 'Bearer t' },
});
const ID = 'abcdefghijklmnop';
const classScope = { kind: 'class', programme: 'certificateNursing', year: 2 };

const students = {
  a: { name: 'Ann', programType: 'certificateNursing', year: 2, setNumber: 15, status: 'active' },
  b: { name: 'Bea', programType: 'certificateNursing', year: 1, setNumber: 16, status: 'active' },
  c: { name: 'Cy', programType: 'certificateNursing', year: 2, status: 'dropped' },
};

function tools({ role = 'staffMember', status = 'active', stored = [], notice, used } = {}) {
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

describe('custom staff notices', () => {
  it('builds the audience from a class, a set or a student', () => {
    assert.equal(scopeAudience(classScope), 'p_certificateNursing_y_2');
    assert.equal(scopeAudience({ kind: 'set', programme: 'certificateNursing', setNumber: 15.5 }),
      'p_certificateNursing_set_15-5');
    assert.equal(scopeAudience({ kind: 'student', studentId: 'a' }), 's_a');
    assert.equal(scopeAudience({ kind: 'class', programme: 'x', year: 2 }), null);
    assert.equal(scopeAudience({ kind: 'set', programme: 'certificateNursing', setNumber: 15.3 }), null);
  });

  it('sends typed text to a class and pushes to its topic', async () => {
    const t = tools();
    await sendStaffNotice(post({ requestId: ID, title: 'Chapel', body: 'Hours', scope: classScope }), {}, t);
    assert.deepEqual(t.calls.topics, ['school_p_certificateNursing_y_2']);
    assert.equal(t.calls.created[0].doc.fromName, 'Rev. Sam, Chaplain');
  });

  it('keeps a date the notice is about, and refuses an impossible one', async () => {
    const t = tools();
    await sendStaffNotice(post({ requestId: ID, title: 'Match', body: 'Netball final', scope: classScope, eventDate: '2027-02-20' }), {}, t);
    assert.equal(t.calls.created[0].doc.eventDate, '2027-02-20');
    const none = tools();
    await sendStaffNotice(post({ requestId: ID, title: 'Match', body: 'No date', scope: classScope }), {}, none);
    assert.equal('eventDate' in none.calls.created[0].doc, false);
    await assert.rejects(
      sendStaffNotice(post({ requestId: ID, title: 'Match', body: 'x', scope: classScope, eventDate: '2027-02-30' }), {}, tools()),
      (e) => e.status === 400,
    );
  });

  it('stops a sender after 20 notices in a day, and counts each one sent', async () => {
    const t = tools({ used: 3 });
    await sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B', scope: classScope }), {}, t);
    assert.equal(t.calls.counter.doc.count, 4);
    const full = tools({ used: 20 });
    await assert.rejects(
      sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B', scope: classScope }), {}, full),
      (e) => e.status === 429);
    assert.equal(full.calls.created.length, 0);
  });

  it('needs typed text or a file, and a real scope', async () => {
    await assert.rejects(sendStaffNotice(post({ requestId: ID, title: 'T', scope: classScope }), {}, tools()));
    await assert.rejects(sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B' }), {}, tools()));
  });

  it('sends an uploaded file only if the sender uploaded it', async () => {
    const env = { BUCKET: { head: async () => null } };
    await assert.rejects(sendStaffNotice(
      post({ requestId: ID, title: 'T', fileName: 'a.pdf', scope: classScope }), env, tools()));
    const key = `student-notices/${ID}/a.pdf`;
    const t = tools({ stored: [key] });
    const ok = { BUCKET: t._bucket };
    await sendStaffNotice(post({ requestId: ID, title: 'T', fileName: 'a.pdf', scope: classScope }), ok, t);
    assert.deepEqual(t.calls.created[0].doc.file, { name: 'a.pdf', key });
  });

  it('lets the Registrar and the Bursar send, and refuses the Principal', async () => {
    for (const role of ['registrar', 'bursar']) {
      const res = await staffNoticeTargets(get(), {}, tools({ role }));
      assert.equal(res.status, 200);
    }
    await assert.rejects(staffNoticeTargets(get(), {}, tools({ role: 'principal' })));
  });

  it('refuses a student who is not studying, and the Principal', async () => {
    await assert.rejects(sendStaffNotice(
      post({ requestId: ID, title: 'T', body: 'B', scope: { kind: 'student', studentId: 'c' } }), {}, tools()));
    await assert.rejects(sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B', scope: classScope }),
      {}, tools({ role: 'principal' })));
    await assert.rejects(staffNoticeTargets(get(), {}, tools({ role: 'principal' })));
  });

  it('lists only names and class/set of students who are studying', async () => {
    const data = await (await staffNoticeTargets(get(), {}, tools())).json();
    assert.deepEqual(data.students.map((s) => s.name), ['Ann', 'Bea']);
    assert.deepEqual(Object.keys(data.students[0]).sort(),
      ['id', 'name', 'programme', 'setNumber', 'year']);
  });

  it('shows a student a notice for their class, set or own id, and not others', async () => {
    const rows = [
      { id: 'k', audience: ['p_certificateNursing_y_2'] },
      { id: 's', audience: ['p_certificateNursing_set_15'] },
      { id: 'me', audience: ['s_a'] },
      { id: 'other', audience: ['s_b'] },
      { id: 'set16', audience: ['p_certificateNursing_set_16'] },
    ];
    const t = tools();
    t.query = async () => rows;
    const data = await (await studentNotices(get(), {}, t)).json();
    assert.deepEqual(data.notices.map((n) => n.id), ['k', 's', 'me']);
  });

  it('gives the file only to a student the notice was sent to', async () => {
    const env = { BUCKET: { get: async () => ({
      body: 'x', size: 1, writeHttpMetadata() {},
    }) } };
    const file = { name: 'a.pdf', key: `student-notices/${ID}/a.pdf` };
    const open = await studentNoticeFile(get(), env,
      tools({ notice: { audience: ['s_a'], file } }), ID);
    assert.equal(open.status, 200);
    await assert.rejects(studentNoticeFile(get(), env,
      tools({ notice: { audience: ['s_b'], file } }), ID));
  });

  it('lists the files sent to a student for a sender, not for the Principal', async () => {
    const t = tools({ role: 'registrar' });
    t.read = ((orig) => async (e, path) => path === 'students/a' ? students.a : orig(e, path))(t.read);
    t.query = async () => [
      { id: 'n1', title: 'Circular', file: { name: 'c.pdf', key: 'k' }, audience: ['p_certificateNursing_y_2'], fromName: 'X' },
      { id: 'n2', title: 'Other class', file: { name: 'o.pdf', key: 'k2' }, audience: ['p_certificateNursing_y_1'] },
      { id: 'n3', title: 'Typed only', audience: ['s_a'] },
    ];
    const data = await (await studentDocuments(get(), {}, t, 'a')).json();
    assert.deepEqual(data.documents.map((d) => d.id), ['n1']);
    await assert.rejects(studentDocuments(get(), {}, tools({ role: 'principal' }), 'a'));
  });
});
