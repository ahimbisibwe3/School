import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { runRolloverJob } from '../src/rollover.js';
import {
  env,
  at,
  day,
  student,
  fake,
  cal,
} from './_rollover_helpers.js';

describe('Rollover job', () => {
  it('does nothing without a calendar or before the start date', async () => {
    const none = fake();
    assert.deepEqual(await runRolloverJob(env, none.tools, day('2027-01-11')), { action: 'none' });
    const early = fake({ semester: cal(), students: [student('a')] });
    assert.deepEqual(await runRolloverJob(env, early.tools, day('2027-01-10')), { action: 'none' });
    assert.equal(early.state.students.get('a').semester, 1);
    assert.equal(early.state.commits, 0);
  });
  it('starts at the school day, not the UTC day', async () => {
    const f = fake({ semester: cal(), students: [student('a')] });
    // 2027-01-10 21:30 UTC is already 2027-01-11 at the school (UTC+3).
    const r = await runRolloverJob(env, f.tools, at('2027-01-10T21:30:00Z'));
    assert.equal(r.action, 'rolled');
    const before = fake({ semester: cal(), students: [student('a')] });
    assert.equal((await runRolloverJob(env, before.tools, at('2027-01-10T20:30:00Z'))).action, 'none');
  });
  it('moves only Active students, one semester, and holds the rest', async () => {
    const f = fake({
      semester: cal(),
      students: [
        student('a'),
        student('b', { year: 1, semester: 2 }),
        student('c', { year: 2, semester: 2 }),
        student('d', { status: undefined }),
        student('e', { status: 'pushedBack' }),
        student('f', { status: 'onLeave' }),
        student('g', { status: 'completedCourse' }),
        student('h', { status: 'transferredOut' }),
        student('i', { status: 'courseTerminated' }),
        student('j', { status: 'terminated' }),
        student('k', { year: 3, semester: 1 }),
        student('l', { programType: 'diplomaExtensionNursing', year: 2, semester: 1 }),
        student('m', { status: 'archived' }),
        student('n', { programType: 'nonsense' }),
      ],
    });
    const r = await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual(r, { action: 'rolled', moved: 4 });
    const s = (id) => f.state.students.get(id);
    assert.deepEqual([s('a').year, s('a').semester], [1, 2]);
    assert.deepEqual([s('b').year, s('b').semester], [2, 1]);
    assert.deepEqual([s('c').year, s('c').semester], [3, 1]);
    assert.deepEqual([s('d').year, s('d').semester], [1, 2]);
    for (const id of ['e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n']) {
      assert.deepEqual([s(id).year, s(id).semester], id === 'k' ? [3, 1] : id === 'l' ? [2, 1] : [1, 1], id);
      assert.equal(s(id).rolledFor, undefined, id);
    }
    assert.equal(s('a').rolledFor, '2027-01-11');
  });
  it('tells each active Registrar what happened, once', async () => {
    const f = fake({
      semester: cal(),
      students: [student('a'), student('e', { status: 'pushedBack' }),
        student('f', { status: 'onLeave' }), student('k', { year: 3, semester: 1 })],
    });
    await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual([...f.state.notices.keys()], ['semester_rollover_2027-01-11_reg1']);
    const n = f.state.notices.get('semester_rollover_2027-01-11_reg1');
    assert.equal(n.toUid, 'reg1');
    assert.equal(n.kind, 'semester_rollover');
    assert.match(n.body, /1 student moved up/);
    assert.match(n.body, /1 pushed back/);
    assert.match(n.body, /1 on leave/);
    assert.match(n.body, /1 in their last semester/);
    assert.equal(n.readAt, null);
  });
  it('moves the calendar on: the next dates become the current ones', async () => {
    const f = fake({ semester: cal(), students: [student('a')] });
    await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.equal(f.state.semester.startsOn, '2027-01-11');
    assert.equal(f.state.semester.endsOn, '2027-05-28');
    assert.equal(f.state.semester.nextStartsOn, null);
    assert.equal(f.state.semester.nextEndsOn, null);
    assert.equal(f.state.semester.studentsRolledFor, '2027-01-11');
  });
  it('is safe to run again: nobody moves twice', async () => {
    const f = fake({ semester: cal(), students: [student('a')] });
    await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2027-01-11')), { action: 'none' });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2027-01-12')), { action: 'none' });
    assert.equal(f.state.students.get('a').semester, 2);
    assert.equal(f.state.notices.size, 1);
  });
});
