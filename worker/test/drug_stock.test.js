import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { adjustStock, saveStockItem } from '../src/drug_stock.js';

const env = { FIREBASE_PROJECT_ID: 'test-project' };
const post = (body) => new Request('https://worker.example/stock/x', {
  method: 'POST',
  headers: { Authorization: 'Bearer firebase-id-token', 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

const staff = [
  { id: 'p-1', status: 'active', role: 'principal', name: 'Principal' },
  { id: 'd-1', status: 'active', role: 'deputyPrincipal', name: 'Deputy' },
  { id: 'b-1', status: 'active', role: 'bursar', name: 'Bursar' },
  { id: 'r-1', status: 'active', role: 'registrar', name: 'Registrar' },
];
const nurseDoc = { status: 'active', role: 'staffMember', roles: ['nurse'], name: 'Nurse Joy' };

function toolsFor({ caller = nurseDoc, items = {} } = {}) {
  const docs = { ...items };
  const created = [];
  return {
    docs, created,
    verifyIdToken: async () => 'n-1',
    read: async (_env, path) => (path === 'staff/n-1' ? caller : docs[path.replace('drug_stock/', '')] ?? null),
    writeDocument: async (_env, path, data) => { docs[path.replace('drug_stock/', '')] = data; },
    createDocument: async (_env, collection, id, data) => { created.push({ collection, id, data }); return true; },
    query: async (_env, path) => (String(path).startsWith('/notification_devices') ? [] : staff),
    deleteDocument: async () => {},
    sendPush: async () => ({ sent: false }),
  };
}

const ITEM = 'item_abcdefghij1234567890';
const paracetamol = { name: 'Paracetamol 500 mg', unit: 'tablets', quantity: 30, reorderLevel: 20, expiryDate: null };

describe('Drug stock', () => {
  it('lets only the Nurse change the stock', async () => {
    const tools = toolsFor({ caller: { status: 'active', role: 'staffMember', roles: [], name: 'Cook' }, items: { [ITEM]: paracetamol } });
    await assert.rejects(adjustStock(post({ itemId: ITEM, change: -1, reason: 'x' }), env, tools), (e) => e.status === 403);
    await assert.rejects(saveStockItem(post({ name: 'Gauze', unit: 'rolls', reorderLevel: 2, quantity: 5 }), env, tools), (e) => e.status === 403);
  });

  it('adds an item with an opening line in the log', async () => {
    const tools = toolsFor();
    const res = await saveStockItem(post({ name: 'Gauze', unit: 'rolls', reorderLevel: 2, quantity: 10, expiryDate: '2028-01-31' }), env, tools);
    const { id, quantity } = await res.json();
    assert.equal(quantity, 10);
    assert.equal(tools.docs[id].expiryDate, '2028-01-31');
    assert.equal(tools.created[0].collection, 'drug_stock_log');
    assert.equal(tools.created[0].data.reason, 'Opening stock');
  });

  it('rejects a bad date and a bad re-order level', async () => {
    const tools = toolsFor();
    await assert.rejects(saveStockItem(post({ name: 'Gauze', unit: 'rolls', reorderLevel: 2, quantity: 1, expiryDate: '2028-02-31' }), env, tools), (e) => e.status === 400);
    await assert.rejects(saveStockItem(post({ name: 'Gauze', unit: 'rolls', reorderLevel: -1, quantity: 1 }), env, tools), (e) => e.status === 400);
  });

  it('tells the Principal, Deputy and Bursar (not the Registrar) when an item runs out', async () => {
    const tools = toolsFor({ items: { [ITEM]: { ...paracetamol, quantity: 5, reorderLevel: 0 } } });
    const res = await adjustStock(post({ itemId: ITEM, change: -5, reason: 'Dispensed to ward' }), env, tools);
    const out = await res.json();
    assert.equal(out.quantity, 0);
    assert.equal(out.alert, 'out');
    assert.equal(out.notified, 3);
    const notices = tools.created.filter((c) => c.collection === 'notices');
    assert.deepEqual(notices.map((n) => n.data.toUid).sort(), ['b-1', 'd-1', 'p-1']);
    assert.equal(notices[0].data.kind, 'stock_alert');
    assert.match(notices[0].data.body, /out of stock/);
  });

  it('warns once when the stock falls to the re-order level, not again below it', async () => {
    const tools = toolsFor({ items: { [ITEM]: paracetamol } });
    const first = await (await adjustStock(post({ itemId: ITEM, change: -12, reason: 'Dispensed' }), env, tools)).json();
    assert.equal(first.alert, 'low');
    const second = await (await adjustStock(post({ itemId: ITEM, change: -3, reason: 'Dispensed' }), env, tools)).json();
    assert.equal(second.alert, null);
    assert.equal(second.notified, 0);
  });

  it('refuses to take out more than is in stock, and a change of zero', async () => {
    const tools = toolsFor({ items: { [ITEM]: paracetamol } });
    await assert.rejects(adjustStock(post({ itemId: ITEM, change: -31, reason: 'x' }), env, tools), (e) => e.status === 409);
    await assert.rejects(adjustStock(post({ itemId: ITEM, change: 0, reason: 'x' }), env, tools), (e) => e.status === 400);
    assert.equal(tools.docs[ITEM].quantity, 30);
  });

  it('adds stock without an alert and logs who did it', async () => {
    const tools = toolsFor({ items: { [ITEM]: { ...paracetamol, quantity: 0 } } });
    const out = await (await adjustStock(post({ itemId: ITEM, change: 100, reason: 'Delivery' }), env, tools)).json();
    assert.equal(out.quantity, 100);
    assert.equal(out.alert, null);
    const line = tools.created.find((c) => c.collection === 'drug_stock_log').data;
    assert.equal(line.byName, 'Nurse Joy');
    assert.equal(line.change, 100);
  });
});
