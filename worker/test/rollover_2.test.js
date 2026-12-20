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

  it('never moves a student twice, even if a run is cut off after moving them', async () => {
    const f = fake({ semester: cal(), students: [student('a'), student('b')] });
    // Someone is already moved (an earlier run stopped before the calendar).
    f.state.students.set('a', { ...student('a'), semester: 2, rolledFor: '2027-01-11' });
    const r = await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual(r, { action: 'rolled', moved: 2 });
    assert.equal(f.state.students.get('a').semester, 2);
    assert.equal(f.state.students.get('b').semester, 2);
  });

  it('carries on after a failed commit and finishes the next run', async () => {
    const many = Array.from({ length: 1200 }, (_, i) => student(`s${String(i).padStart(4, '0')}`));
    const f = fake({ semester: cal(), students: many, failCommitAt: 2 });
    await assert.rejects(runRolloverJob(env, f.tools, day('2027-01-11')));
    const movedSoFar = [...f.state.students.values()].filter((s) => s.rolledFor).length;
    assert.equal(movedSoFar, 500); // first page landed, second failed
    assert.equal(f.state.notices.size, 0);
    assert.equal(f.state.semester.nextStartsOn, '2027-01-11'); // calendar not moved yet

    const r = await runRolloverJob(env, f.tools, day('2027-01-12'));
    assert.deepEqual(r, { action: 'rolled', moved: 1200 });
    for (const s of f.state.students.values()) {
      assert.equal(s.semester, 2);
      assert.equal(s.rolledFor, '2027-01-11');
    }
    assert.equal(f.state.notices.size, 1);
  });

  it('works through 500 students a commit', async () => {
    const many = Array.from({ length: 1001 }, (_, i) => student(`s${String(i).padStart(4, '0')}`));
    const f = fake({ semester: cal(), students: many });
    const r = await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual(r, { action: 'rolled', moved: 1001 });
    assert.equal(f.state.commits, 3);
  });

  it('keeps the calendar until the Trash clean of the old end date is done', async () => {
    const f = fake({ semester: cal({ cleanedFor: undefined }), students: [student('a')] });
    const r = await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.deepEqual(r, { action: 'moved', moved: 1 });
    assert.equal(f.state.semester.endsOn, '2026-12-18');
    assert.equal(f.state.semester.nextStartsOn, '2027-01-11');
    // Trash gets cleaned; the next run only moves the calendar.
    f.state.semester.cleanedFor = '2026-12-18';
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2027-01-12')), { action: 'promoted' });
    assert.equal(f.state.semester.endsOn, '2027-05-28');
    assert.equal(f.state.students.get('a').semester, 2);
  });

  it('clears the end date, and says so, when the next end date was never set', async () => {
    const f = fake({ semester: cal({ nextEndsOn: undefined }), students: [student('a')] });
    await runRolloverJob(env, f.tools, day('2027-01-11'));
    assert.equal(f.state.semester.endsOn, null);
    assert.equal(f.state.semester.startsOn, '2027-01-11');
    const n = f.state.notices.get('semester_rollover_2027-01-11_reg1');
    assert.match(n.body, /end date is not set/);
  });

  it('ignores a next start date that is not a real date', async () => {
    const f = fake({ semester: cal({ nextStartsOn: '2027-02-30' }), students: [student('a')] });
    assert.deepEqual(await runRolloverJob(env, f.tools, day('2027-03-05')), { action: 'reminded' });
    assert.equal(f.state.students.get('a').semester, 1);
  });
});
