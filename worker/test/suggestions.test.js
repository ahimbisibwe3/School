import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  sendSuggestion, suggestionRecipients, staffReply, canHandle, complainantAct,
} from '../src/suggestions.js';
import { req, records, tools } from './_suggestions_shared.js';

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

describe('suggestion box limits', () => {
  const open = (status) => ({ fromUid: 'stu', toUid: 't1', toRole: 'tutor', status });

  it('refuses a staff reply to a withdrawn message', async () => {
    const t = tools({ 'suggestions/abc': open('withdrawn') });
    await assert.rejects(staffReply(req({ body: 'Hi' }, 't1'), {}, t, 'abc'), /withdrawn/);
    assert.equal(t.created.length, 0);
  });

  it('stops follow-up replies at ten a day', async () => {
    const t = tools({ 'suggestions/abc': open('open') });
    for (let i = 0; i < 10; i++) {
      await complainantAct(req({ body: 'More' }), {}, t, 'abc', 'reply');
    }
    await assert.rejects(complainantAct(req({ body: 'More' }), {}, t, 'abc', 'reply'), /10 replies/);
  });
});
