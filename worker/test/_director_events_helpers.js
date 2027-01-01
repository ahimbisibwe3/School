
const env = { FIREBASE_PROJECT_ID: 'test-project' };

const post = (body) => new Request('https://worker.example/notifications/director-events', {
  method: 'POST',
  headers: { Authorization: 'Bearer firebase-id-token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

function toolsFor({ caller, proposal, existing = new Set() } = {}) {
  const writes = [];
  const pushes = [];
  return {
    writes,
    pushes,
    verifyIdToken: async () => 'dir-1',
    read: async (_env, path) => {
      if (path === 'staff/dir-1') return caller ?? null;
      if (path === 'principal_terminations/prop1') return proposal ?? null;
      return null;
    },
    query: async (_env, parent) => {
      if (parent === '') {
        return [
          { id: 'dir-1', role: 'director', status: 'active' },
          { id: 'dir-2', role: 'director', status: 'active' },
          { id: 'dir-3', role: 'director', status: 'suspended' },
          { id: 'prin-1', role: 'principal', status: 'active' },
        ];
      }
      return [{ id: 'dev1', token: 'fcm-token' }];
    },
    createDocument: async (_env, collection, id, data) => {
      if (existing.has(id)) return false;
      writes.push({ collection, id, data });
      return true;
    },
    deleteDocument: async () => {},
    sendPush: async (_env, token, notice) => {
      pushes.push({ token, notice });
      return { sent: true, invalid: false };
    },
  };
}

const director = { status: 'active', role: 'director', name: 'Dir One', leading: false };

export {
  env,
  post,
  toolsFor,
  director,
};
