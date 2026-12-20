import assert from 'node:assert/strict';

const env = { FIREBASE_PROJECT_ID: 'test-project' };

const at = (iso) => new Date(iso);

// 09:00 at the school on the given day.
const day = (d) => at(`${d}T06:00:00Z`);

const student = (id, extra = {}) => ({
  id, programType: 'certificateNursing', year: 1, semester: 1, status: 'active', ...extra,
});

// A small fake Firestore: just what the job reads and writes. `pageLimit`
// lets a test stop the job part way by failing the Nth commit.
function fake({ semester = null, students = [], failCommitAt = null } = {}) {
  const state = {
    semester: semester && { ...semester },
    students: new Map(students.map((s) => [s.id, { ...s }])),
    staff: [
      { id: 'reg1', role: 'registrar', status: 'active' },
      { id: 'reg2', role: 'registrar', status: 'suspended' },
      { id: 'tut1', role: 'tutor', status: 'active' },
    ],
    notices: new Map(),
    commits: 0,
    semesterWrites: [],
  };
  const tools = {
    read: async (_env, path) => {
      assert.equal(path, 'settings/semester');
      return state.semester ? { ...state.semester } : null;
    },
    query: async (_env, parent, q) => {
      assert.equal(parent, '');
      const name = q.from[0].collectionId;
      if (name === 'staff') return state.staff.filter((s) => s.role === 'registrar');
      assert.equal(name, 'students');
      assert.ok(q.limit <= 500);
      const ids = [...state.students.keys()].sort();
      let from = 0;
      if (q.startAt) {
        const after = q.startAt.values[0].referenceValue.split('/').pop();
        from = ids.findIndex((id) => id > after);
        if (from < 0) from = ids.length;
      }
      return ids.slice(from, from + q.limit).map((id) => ({ ...state.students.get(id) }));
    },
    updateDocuments: async (_env, items) => {
      assert.ok(items.length <= 500);
      if (items.length === 0) return;
      state.commits++;
      if (failCommitAt === state.commits) throw new Error('down');
      for (const { path, data } of items) {
        const id = path.split('/')[1];
        state.students.set(id, { ...state.students.get(id), ...data });
      }
    },
    createDocument: async (_env, collection, id, data) => {
      assert.equal(collection, 'notices');
      if (state.notices.has(id)) return false;
      state.notices.set(id, data);
      return true;
    },
    mergeDocument: async (_env, path, data) => {
      assert.equal(path, 'settings/semester');
      state.semesterWrites.push(data);
      state.semester = { ...state.semester, ...data };
    },
  };
  return { state, tools };
}

const cal = (extra = {}) => ({
  startsOn: '2026-08-03', endsOn: '2026-12-18',
  nextStartsOn: '2027-01-11', nextEndsOn: '2027-05-28', cleanedFor: '2026-12-18', ...extra,
});

export {
  env,
  at,
  day,
  student,
  fake,
  cal,
};
