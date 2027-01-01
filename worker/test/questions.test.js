import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { askQuestion, DAILY_QUESTIONS, questionPhoto } from '../src/questions.js';
import { env, later, world, request, ask, fails } from './_questions_shared.js';

describe('student questions', () => {
  it('takes names, subject and topic from the records', async () => {
    const w = world();
    await ask(w, { itemId: 'f1', text: ' Why? ', studentName: 'Fake', subjectId: 'other' });
    const [[, q]] = w.questions();
    assert.equal(q.studentName, 'Mary Banda');
    assert.equal(q.subjectId, 'anat');
    assert.equal(q.topic, 'Bones');
    assert.equal(q.text, 'Why?');
    assert.equal(q.removed, false);
  });

  it('alerts only tutors who cover the topic, without the question', async () => {
    const w = world();
    await ask(w);
    assert.deepEqual(w.pushed.map((p) => p.token), ['token-of/notification_devices/t1']);
    assert.doesNotMatch(w.pushed[0].notice.body, /Mary|Why/);
  });

  it('refuses no link, a bad file and bad text', async () => {
    const w = world();
    for (const itemId of ['old', 'f2', 'none', 'a/b']) await fails(ask(w, { itemId, text: 'x' }), 404);
    for (const text of ['', '  ', 'x'.repeat(501)]) await fails(ask(w, { itemId: 'f1', text }), 400);
    w.state.claims = { sub: 'nobody', pinUntil: later() };
    await fails(ask(w), 403);
    assert.equal(w.questions().length, 0);
  });

  it('stops at the daily limit', async () => {
    const w = world();
    for (let i = 0; i < DAILY_QUESTIONS; i++) await ask(w);
    await fails(ask(w), 429);
    assert.equal(w.questions().length, DAILY_QUESTIONS);
  });

  it('shows the photo only to a tutor who may answer', async () => {
    const w = world();
    const { id } = await (await ask(w)).json();
    const photo = (uid, qid = id) => {
      w.state.claims = { sub: uid };
      return questionPhoto(request(), env, w.tools, qid);
    };
    assert.equal((await (await photo('t1')).arrayBuffer()).byteLength, 3);
    await fails(photo('t2'), 403);
    await fails(photo('s-uid'), 403);
    await fails(photo('t1', 'none'), 403);
    w.store.get(`student_questions/${id}`).removed = true;
    await fails(photo('t1'), 403);
  });
});
