import assert from 'node:assert/strict';

const env = { FIREBASE_PROJECT_ID: 'test-project' };

const at = (iso) => new Date(iso);

// A small fake Firestore: just what the job reads and writes.
function fake({ semester = null, trash = 0, staff, failDelete = false } = {}) {
  const state = {
    semester: semester && { ...semester },
    trash: Array.from({ length: trash }, (_, i) => `t${i}`),
    staff: staff ?? [
      { id: 'reg1', role: 'registrar', status: 'active' },
      { id: 'reg2', role: 'registrar', status: 'suspended' },
      { id: 'tut1', role: 'tutor', status: 'active' },
    ],
    notices: new Map(),
    deleted: [],
    commits: 0,
    writes: [],
  };
  const tools = {
    read: async (_env, path) => {
      assert.equal(path, 'settings/semester');
      return state.semester ? { ...state.semester } : null;
    },
    query: async (_env, parent, q) => {
      assert.equal(parent, '');
      const name = q.from[0].collectionId;
      if (name === 'staff') {
        assert.equal(q.where.fieldFilter.value.stringValue, 'registrar');
        return state.staff.filter((s) => s.role === 'registrar');
      }
      assert.equal(name, 'trash');
      return state.trash.slice(0, q.limit).map((id) => ({ id }));
    },
    deleteDocuments: async (_env, paths) => {
      assert.ok(paths.length <= 500);
      if (failDelete) throw new Error('down');
      state.commits++;
      for (const p of paths) {
        state.deleted.push(p);
        state.trash = state.trash.filter((id) => `trash/${id}` !== p);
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
      state.writes.push(data);
      state.semester = { ...state.semester, ...data };
    },
  };
  return { state, tools };
}

export {
  env,
  at,
  fake,
};
