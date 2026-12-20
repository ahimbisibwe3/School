import { admissions } from '../src/admissions.js';
import { phone } from '../src/admissions_form.js';

const env = () => {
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

function world() {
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

const form = (changes = {}) => ({
  intake: 'JULY27',
  programmes: ['certificateNursing', 'diplomaDirectNursing'],
  fullName: 'Test Applicant',
  gender: 'female',
  dateOfBirth: '2005-03-14',
  phone: '0700 000001',
  sponsorName: 'Test Sponsor',
  sponsorPhone: '+256700000002',
  previousSchool: 'Test School',
  indexNumber: 'u0000/001',
  grades: ['Biology', 'Chemistry', 'Physics', 'Mathematics', 'English']
    .map((subject) => ({ subject, grade: 'B' })),
  consent: true,
  ...changes,
});

const letter = {
  semester: 'Semester 1, July 2027',
  className: 'Year 1 Direct Nursing',
  startDate: '2027-08-02',
  subjects: ['Anatomy', 'Nursing fundamentals'],
  requirements: 'Bring two passport photos and a mattress.',
  schoolInfo: 'Reporting time is 8am.',
};

const JPG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1]);

const PDF = new Uint8Array([0x25, 0x50, 0x44, 0x46, 1]);

const PNG = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 1]);

const fails = (status) => (error) => error.status === status;

async function draft(w) {
  return (await w.call('POST', '/admissions/applications', { json: form() })).json();
}

async function attach(w, { id, token }) {
  const base = `/admissions/applications/${id}`;
  await w.call('PUT', `${base}/photo?name=me.jpg`, { bytes: JPG, token });
  await w.call('PUT', `${base}/proof?name=payment.png`, { bytes: PNG, token });
  return (await w.call('POST', `${base}/documents?name=uce.pdf`, { bytes: PDF, token })).json();
}

const submit = (w, { id, token }, payment = { method: 'school' }) =>
  w.call('POST', `/admissions/applications/${id}/submit`, { token, json: { payment } });

const momo = (changes = {}) =>
  ({ method: 'mtn', payerPhone: '0700000003', transactionId: 'tx 1234567', ...changes });

async function paidClaim(w, payment = momo()) {
  const app = await draft(w);
  await attach(w, app);
  const { reference } = await (await submit(w, app, payment)).json();
  return { ...app, reference };
}

const decide = (w, app, json, staff = 'bur') =>
  w.call('POST', `/admissions/applications/${app.id}/payment`, { json, staff });

const statusOf = async (w, app) => (await w.call('POST', '/admissions/status',
  { json: { reference: app.reference, phone: '0700000001' } })).json();

export {
  env,
  world,
  form,
  letter,
  JPG,
  PDF,
  PNG,
  fails,
  draft,
  attach,
  submit,
  momo,
  paidClaim,
  decide,
  statusOf,
};
