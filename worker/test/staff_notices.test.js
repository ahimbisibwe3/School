import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendStaffNotice, sendOneStudentNotice, staffNoticeTargets, staffNoticeNames, studentNoticeFile, studentDocuments, staffNoticeFile,
} from '../src/staff_notices.js';
import { studentNotices } from '../src/student_notices.js';
import { scopeAudience } from '../src/student_notice_audience.js';
import { post, get, ID, classScope, students, tools } from './_staff_notices_shared.js';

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
  it('lets the Registrar, the Bursar, the Principal and the Deputy send', async () => {
    for (const role of ['registrar', 'bursar', 'principal', 'deputyPrincipal']) {
      const res = await staffNoticeTargets(get(), {}, tools({ role }));
      assert.equal(res.status, 200);
      assert.ok((await res.json()).students, `${role} sees the students`);
    }
  });
  it('refuses a student who is not studying; the Principal and the Deputy reach a class, a set or one student', async () => {
    await assert.rejects(sendStaffNotice(
      post({ requestId: ID, title: 'T', body: 'B', scope: { kind: 'student', studentId: 'c' } }),
      {}, tools({ role: 'registrar' })), (e) => e.status === 404);
    for (const role of ['principal', 'deputyPrincipal']) {
      const t = tools({ role });
      await sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B', scope: classScope }), {}, t);
      assert.equal(t.calls.created.length, 1);
      const one = tools({ role });
      await sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B',
        scope: { kind: 'student', studentId: 'a' } }), {}, one);
      assert.equal(one.calls.created.length, 1);
    }
  });
  it('the one-student endpoint sends to that student and refuses a class or set, whatever is sent', async () => {
    const t = tools({ role: 'registrar' });
    await sendOneStudentNotice(post({
      requestId: ID, title: 'T', body: 'B', scope: { kind: 'student', studentId: 'a' },
    }), {}, t);
    assert.equal(t.calls.created.length, 1);
    for (const scope of [classScope,
      { kind: 'set', programme: 'certificateNursing', setNumber: 15 }]) {
      // With or without a flag: the endpoint decides, not the request.
      for (const extra of [{}, { studentOnly: false }]) {
        const refused = tools({ role: 'registrar' });
        await assert.rejects(sendOneStudentNotice(
          post({ requestId: ID, title: 'T', body: 'B', scope, ...extra }), {}, refused),
        (e) => e.status === 400);
        assert.equal(refused.calls.created.length, 0);
      }
    }
  });
});
