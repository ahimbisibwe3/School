import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendStaffNotice, sendOneStudentNotice, staffNoticeTargets, staffNoticeNames, studentNoticeFile, studentDocuments, staffNoticeFile,
} from '../src/staff_notices.js';
import { studentNotices } from '../src/student_notices.js';
import { scopeAudience } from '../src/student_notice_audience.js';
import { post, get, ID, classScope, students, tools } from './_staff_notices_shared.js';

describe('custom staff notices', () => {
  it('the one-student endpoint refuses custom staff, and lets the Principal and the Deputy through', async () => {
    const scope = { kind: 'student', studentId: 'a' };
    const refused = tools({ role: 'staffMember' });
    await assert.rejects(sendOneStudentNotice(
      post({ requestId: ID, title: 'T', body: 'B', scope }), {}, refused));
    assert.equal(refused.calls.created.length, 0);
    for (const role of ['principal', 'deputyPrincipal']) {
      const sent = tools({ role });
      await sendOneStudentNotice(post({ requestId: ID, title: 'T', body: 'B', scope }), {}, sent);
      assert.equal(sent.calls.created.length, 1);
    }
  });
  it('the general endpoint still lets the Registrar write to a class', async () => {
    const t = tools({ role: 'registrar' });
    await sendStaffNotice(post({ requestId: ID, title: 'T', body: 'B', scope: classScope }), {}, t);
    assert.equal(t.calls.created.length, 1);
  });
  it('leaves out archived students, a terminated course included', async () => {
    const t = tools({ role: 'registrar' });
    t.query = async () => [
      { id: 'a', name: 'Ann', programType: 'certificateNursing', year: 2, status: 'active' },
      { id: 'x', name: 'Xan', programType: 'certificateNursing', year: 2, status: 'archived',
        archivedFrom: 'courseTerminated' },
    ];
    const data = await (await staffNoticeTargets(get(), {}, t)).json();
    assert.deepEqual(data.students.map((s) => s.name), ['Ann']);
  });
  it('lists names and class/set of students who are studying, for the Registrar and the Bursar', async () => {
    for (const role of ['registrar', 'bursar']) {
      const data = await (await staffNoticeTargets(get(), {}, tools({ role }))).json();
      assert.deepEqual(data.students.map((s) => s.name), ['Ann', 'Bea']);
      assert.deepEqual(Object.keys(data.students[0]).sort(),
        ['id', 'name', 'programme', 'setNumber', 'year']);
    }
  });
  it('gives custom staff programme, year and set, and no name or id', async () => {
    const res = await staffNoticeTargets(get(), {}, tools());
    const text = await res.text();
    const data = JSON.parse(text);
    assert.equal('students' in data, false);
    assert.deepEqual(data.classes, [
      { programme: 'certificateNursing', year: 2 },
      { programme: 'certificateNursing', year: 1 },
    ]);
    assert.deepEqual(data.sets, [
      { programme: 'certificateNursing', setNumber: 15 },
      { programme: 'certificateNursing', setNumber: 16 },
    ]);
    for (const hidden of ['Ann', 'Bea', 'Cy', '"id"', '"name"']) {
      assert.equal(text.includes(hidden), false, hidden);
    }
  });
  it('refuses custom staff a notice to one student, and lets the Registrar and the Bursar', async () => {
    const body = { requestId: ID, title: 'T', body: 'B', scope: { kind: 'student', studentId: 'a' } };
    const custom = tools();
    await assert.rejects(sendStaffNotice(post(body), {}, custom), (e) => e.status === 403);
    assert.equal(custom.calls.created.length, 0);
    assert.deepEqual(custom.calls.topics, []);
    for (const role of ['registrar', 'bursar']) {
      const t = tools({ role });
      await sendStaffNotice(post(body), {}, t);
      assert.equal(t.calls.created.length, 1);
    }
    // A class or a set stays open to custom staff.
    const ok = tools();
    await sendStaffNotice(post({ ...body, scope: classScope }), {}, ok);
    assert.equal(ok.calls.created.length, 1);
  });
  it('answers a name check with only the names found in the text', async () => {
    const t = tools();
    t.query = async () => [
      { id: 'a', name: 'Ann Okello', programType: 'certificateNursing', year: 2, status: 'active' },
      { id: 'b', name: 'Bea Atim', programType: 'certificateNursing', year: 1, status: 'active' },
      { id: 'c', name: 'Cy', programType: 'certificateNursing', year: 2, status: 'active' },
      { id: 'x', name: 'Xan Ojok', programType: 'certificateNursing', year: 2, status: 'archived' },
    ];
    const res = await staffNoticeNames(post({ text: 'Okello Ann has a fever. Cy too. Xan Ojok.' }), {}, t);
    assert.deepEqual((await res.json()).named, ['Ann Okello']);
    const none = await staffNoticeNames(post({ text: 'Malaria week' }), {}, tools());
    assert.deepEqual((await none.json()).named, []);
    await assert.rejects(staffNoticeNames(post({ text: 'x' }), {}, tools({ role: 'tutor' })));
    await assert.rejects(staffNoticeNames(post({}), {}, tools()), (e) => e.status === 400);
  });
});
