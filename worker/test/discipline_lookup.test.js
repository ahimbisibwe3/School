import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { disciplineStudent, LOOKUP_DAILY_LIMIT } from '../src/discipline_lookup.js';

const ask = (number) => new Request('https://worker.example/discipline/student', {
  method: 'POST', headers: { Authorization: 'Bearer t' },
  body: JSON.stringify({ admissionNumber: number }),
});

const people = {
  ann: { id: 'a', admissionNumber: 'AB1', name: 'Ann', status: 'active', dob: '2001-01-01' },
  old: { id: 'o', admissionNumber: 'AB2', name: 'Old', status: 'courseTerminated' },
  gone: { id: 'g', admissionNumber: 'AB3', name: 'Gone', status: 'active', movedTo: 'AB9' },
};

function tools({ staff = { status: 'active', role: 'staffMember' }, used } = {}) {
  const writes = [];
  return {
    writes,
    verifyIdTokenClaims: async () => ({ sub: 'u' }),
    read: async (_e, path) => path === 'staff/u' ? staff
      : (path.startsWith('discipline_lookup_daily/') && used != null ? { count: used } : null),
    writeDocument: async (_e, path, doc) => { writes.push({ path, doc }); },
    query: async (_e, _p, q) => {
      const number = q.where.fieldFilter.value.stringValue;
      return Object.values(people).filter((s) => s.admissionNumber === number);
    },
  };
}

describe('finding a student to report', () => {
  it('gives only the number and the name, to any verified staff', async () => {
    for (const staff of [
      { status: 'active', role: 'staffMember', roles: ['tutor'] },
      { status: 'active', role: 'staffMember' },
      { status: 'active', role: 'bursar' },
    ]) {
      const res = await disciplineStudent(ask('ab1'), {}, tools({ staff }));
      assert.deepEqual(await res.json(), { admissionNumber: 'AB1', name: 'Ann' });
    }
  });

  it('refuses Directors, suspended staff and the signed out', async () => {
    for (const staff of [
      { status: 'active', role: 'director' },
      { status: 'suspended', role: 'staffMember' },
      { status: 'terminated', role: 'staffMember' },
      null,
    ]) {
      await assert.rejects(disciplineStudent(ask('AB1'), {}, tools({ staff })),
        (e) => e.status === 403);
    }
  });

  it('does not find a terminated or moved student', async () => {
    for (const n of ['AB2', 'AB3', 'AB404']) {
      await assert.rejects(disciplineStudent(ask(n), {}, tools()), (e) => e.status === 404);
    }
  });

  it('stops after the daily limit', async () => {
    await assert.rejects(
      disciplineStudent(ask('AB1'), {}, tools({ used: LOOKUP_DAILY_LIMIT })),
      (e) => e.status === 429);
  });
});
