import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';

export const env = () => {
  const objects = new Map();
  return {
    FIREBASE_PROJECT_ID: 'test-project',
    objects,
    BUCKET: {
      put: async (key, bytes, options) => { objects.set(key, { bytes, ...options }); },
      delete: async (key) => { objects.delete(key); },
      list: async ({ prefix }) => ({
        objects: [...objects].filter(([key]) => key.startsWith(prefix)).map(([key, o]) =>
          ({ key, size: o.bytes.length, customMetadata: o.customMetadata })),
      }),
      get: async (key) => {
        const o = objects.get(key);
        return o && {
          body: o.bytes, size: o.bytes.length, customMetadata: o.customMetadata,
          writeHttpMetadata: (h) => h.set('Content-Type', o.httpMetadata.contentType),
        };
      },
    },
  };
};

export function world() {
  const store = new Map(Object.entries({
    'intakes/JULY27': { label: 'JULY27', admissionOpen: true, uhpabVerified: false },
    'intakes/JAN27': { label: 'JAN27', admissionOpen: false, uhpabVerified: false },
    'staff/reg': { id: 'reg', status: 'active', role: 'registrar' },
    'staff/bur': { id: 'bur', status: 'active', role: 'bursar' },
    'staff/sec': { id: 'sec', status: 'active', role: 'staffMember', roles: ['registrarAssistant'] },
  }));
  const state = { who: 'reg' };
  const pushes = [];
  const tools = {
    verifyIdToken: async () => state.who,
    read: async (_e, path) => store.get(path) ?? null,
    writeDocument: async (_e, path, data) => { store.set(path, data); },
    deleteDocument: async (_e, path) => { store.delete(path); },
    mergeDocument: async (_e, path, data) => { store.set(path, { ...store.get(path), ...data }); },
    createDocument: async (_e, collection, id, data) => {
      if (store.has(`${collection}/${id}`)) return false;
      store.set(`${collection}/${id}`, data);
      return true;
    },
    increment: async (_e, path, field, by) => {
      const next = (Number(store.get(path)?.[field]) || 0) + by;
      store.set(path, { [field]: next });
      return next;
    },
    query: async (_e, parent, q) => {
      if (parent.startsWith('/notification_devices')) return [];
      if (parent.startsWith('/admission_applications/')) {
        const prefix = `${parent.slice(1)}/${q.from[0].collectionId}/`;
        return [...store].filter(([path]) => path.startsWith(prefix))
          .map(([path, doc]) => ({ id: path.split('/').pop(), ...doc }));
      }
      const collection = q.from[0].collectionId;
      const filter = q.where?.fieldFilter;
      return [...store]
        .filter(([path]) => path.startsWith(`${collection}/`))
        .filter(([, doc]) => {
          if (!filter) return true;
          const value = doc[filter.field.fieldPath];
          if (filter.op === 'LESS_THAN') {
            return value !== undefined && value < new Date(filter.value.timestampValue);
          }
          return value === (filter.value.stringValue ?? filter.value.booleanValue);
        })
        .map(([path, doc]) => ({ id: path.split('/')[1], ...doc }));
    },
    sendPush: async (_e, token, notice) => { pushes.push({ token, notice }); return { sent: true }; },
  };
  const bucket = env();
  const call = async (method, path, { json, bytes, token, staff, headers: extra } = {}) => {
    const headers = { ...extra };
    if (token) headers['X-Application-Token'] = token;
    if (staff) { headers.Authorization = 'Bearer t'; state.who = staff; }
    const url = new URL(`https://worker.example${path}`);
    const request = new Request(url, {
      method, headers, body: json ? JSON.stringify(json) : bytes,
    });
    return admissions(request, bucket, url.pathname, tools);
  };
  return { store, tools, env: bucket, call, pushes };
}

export * from './_admissions_helpers_part2.js';
