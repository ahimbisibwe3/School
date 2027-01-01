import { describe, it, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import {
  mine, studentAuth, published, reset, startWorker, issuedBuilt, ISSUED, bearer,
} from './_circular_worker_helpers.js';

let mf;
before(() => { mf = startWorker(); });
after(() => mf.dispose());

const KEY = 'circulars/2027-01/PN12345/circular.pdf';
const FILE = {
  name: 'circular.pdf', key: KEY, contentType: 'application/pdf', size: 11,
};
const { snapshot, ...rest } = issuedBuilt();
const staff = (uid, role, roles) => ({ [`staff/${uid}`]: { status: 'active', role, ...(roles ? { roles } : {}) } });
const DOCS = {
  ...staff('bursar1', 'bursar'), ...staff('asst1', 'staffMember', ['bursarAssistant']),
  ...staff('tutorlike', 'staffMember', []), ...staff('principal1', 'principal'),
  ...staff('reg1', 'registrar'),
};
const asStaff = async (uid, method, path, body) => fetch(new URL(path, await mf.ready), {
  method, headers: { Authorization: `Bearer ${bearer(uid)}` }, body,
});
const put = (uid, name = 'circular.pdf', body = 'hello world') =>
  asStaff(uid, 'PUT', `/files/circulars/2027-01/PN12345/${name}`, body);

describe('circular files: staff', () => {
  beforeEach(() => reset(DOCS, [['2027-01', published()]]));

  it('the Bursar and an assistant upload; the file is never overwritten', async () => {
    assert.equal((await put('bursar1')).status, 201);
    assert.equal((await put('bursar1')).status, 409);
    assert.equal((await put('asst1', 'second.docx')).status, 201);
  });

  it('refuses the Registrar, other staff, a bad name, a bad type and no sign-in', async () => {
    assert.equal((await put('reg1', 'x.pdf')).status, 403);
    assert.equal((await put('tutorlike', 'y.pdf')).status, 403);
    assert.equal((await put('bursar1', 'virus.exe')).status, 415);
    const bad = await fetch(new URL('/files/circulars/2027-01/pn/a.pdf', await mf.ready), { method: 'PUT', body: 'x' });
    assert.equal(bad.status, 404);
    const anon = await fetch(new URL('/files/circulars/2027-01/PN12345/a.pdf', await mf.ready), { method: 'PUT', body: 'x' });
    assert.equal(anon.status, 401);
  });

  it('the Principal may read but not write', async () => {
    await put('bursar1', 'p.pdf');
    assert.equal((await put('principal1', 'q.pdf')).status, 403);
    const got = await asStaff('principal1', 'GET', '/files/circulars/2027-01/PN12345/p.pdf');
    assert.equal(got.status, 200);
    assert.equal(await got.text(), 'hello world');
    assert.equal((await asStaff('bursar1', 'DELETE', '/files/circulars/2027-01/PN12345/p.pdf')).status, 405);
  });
});

describe('circular files: the student', () => {
  const ask = async (body) => fetch(new URL('/circular/file', await mf.ready), {
    method: 'POST', headers: studentAuth(), body: JSON.stringify(body),
  });
  const given = (file = FILE) => ({ [ISSUED]: { ...rest, kind: 'file', file }, ...DOCS });

  beforeEach(async () => {
    reset(given(), [['2027-01', published()]]);
    await put('bursar1');
  });

  it('gives the student his own file, to download or to print inline', async () => {
    const down = await ask(mine());
    assert.equal(down.status, 200);
    assert.equal(await down.text(), 'hello world');
    assert.match(down.headers.get('content-disposition'), /^attachment/);
    const inline = await ask({ ...mine(), inline: true });
    assert.match(inline.headers.get('content-disposition'), /^inline/);
  });

  it('refuses no sign-in and gives nothing for a built circular', async () => {
    const anon = await fetch(new URL('/circular/file', await mf.ready), { method: 'POST', body: '{}' });
    assert.equal(anon.status, 401);
    reset({ [ISSUED]: issuedBuilt(), ...DOCS }, [['2027-01', published()]]);
    assert.equal((await ask(mine())).status, 404);
  });

  it('never serves a file the student was not given', async () => {
    reset(given({ ...FILE, key: 'circulars/2027-01/OTHER123/circular.pdf' }), [['2027-01', published()]]);
    assert.equal((await ask(mine())).status, 404);
  });

  it('allows only POST', async () => {
    const res = await fetch(new URL('/circular/file', await mf.ready));
    assert.equal(res.status, 405);
  });
});
