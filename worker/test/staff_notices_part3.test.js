import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendStaffNotice, sendOneStudentNotice, staffNoticeTargets, staffNoticeNames, studentNoticeFile, studentDocuments, staffNoticeFile,
} from '../src/staff_notices.js';
import { studentNotices } from '../src/student_notices.js';
import { scopeAudience } from '../src/student_notice_audience.js';
import { post, get, ID, classScope, students, tools } from './_staff_notices_shared.js';

describe('custom staff notices', () => {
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
  it('lists the files sent to a student for a sender, the Principal included', async () => {
    const t = tools({ role: 'registrar' });
    t.read = ((orig) => async (e, path) => path === 'students/a' ? students.a : orig(e, path))(t.read);
    t.query = async () => [
      { id: 'n1', title: 'Circular', file: { name: 'c.pdf', key: 'k' }, audience: ['p_certificateNursing_y_2'], fromName: 'X' },
      { id: 'n2', title: 'Other class', file: { name: 'o.pdf', key: 'k2' }, audience: ['p_certificateNursing_y_1'] },
      { id: 'n3', title: 'Typed only', audience: ['s_a'] },
    ];
    const data = await (await studentDocuments(get(), {}, t, 'a')).json();
    assert.deepEqual(data.documents.map((d) => d.id), ['n1']);
    const byPrincipal = tools({ role: 'principal' });
    byPrincipal.read = t.read;
    byPrincipal.query = t.query;
    assert.equal((await studentDocuments(get(), {}, byPrincipal, 'a')).status, 200);
  });
  it('keeps one student\'s documents from custom staff', async () => {
    await assert.rejects(studentDocuments(get(), {}, tools({ role: 'staffMember' }), 'a'),
      (e) => e.status === 403);
  });
  it('lets custom staff open only the files they sent', async () => {
    const file = { name: 'a.pdf', key: `student-notices/${ID}/a.pdf` };
    const env = { BUCKET: { get: async () => ({ body: 'x', size: 1, writeHttpMetadata() {} }) } };
    const other = tools({ role: 'staffMember', notice: { audience: ['s_a'], file, fromUid: 'someone-else' } });
    await assert.rejects(staffNoticeFile(get(), env, other, ID), (e) => e.status === 404);
    const own = tools({ role: 'staffMember', notice: { audience: ['p_certificateNursing_y_2'], file, fromUid: 'u' } });
    assert.equal((await staffNoticeFile(get(), env, own, ID)).status, 200);
    const reg = tools({ role: 'registrar', notice: { audience: ['s_a'], file, fromUid: 'someone-else' } });
    assert.equal((await staffNoticeFile(get(), env, reg, ID)).status, 200);
  });
});
