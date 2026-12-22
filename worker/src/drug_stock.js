// The Nurse's drug stock. Only the Worker writes it (the rules close it to
// every client), so a stock-out alert cannot be skipped or forged:
//
//   POST /stock/items    { id?, name, unit, reorderLevel, expiryDate?, quantity? }
//   POST /stock/adjust   { itemId, change, reason }
//
// Reading is in the rules: the Nurse, the Principal and Deputy, the Registrar
// (read only) and the Bursar. Every change leaves a line in drug_stock_log.
// When an item runs out, or falls to its re-order level, the Principal, the
// Deputy and the Bursar each get a notice.

import { HttpError } from './common.js';
import { bearerToken, jsonBody } from './notification_recipients.js';
import { tell } from './approval_events_tell.js';

const ITEM_ID = /^[A-Za-z0-9_-]{8,60}$/;
const DAY = /^\d{4}-\d{2}-\d{2}$/;
const ALERTED = ['principal', 'deputyPrincipal', 'bursar'];
const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

async function nurse(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  const roles = Array.isArray(staff?.roles) ? staff.roles : [];
  if (staff?.status !== 'active' || staff.role !== 'staffMember' || !roles.includes('nurse')) {
    throw new HttpError(403, 'Only the Nurse can change the drug stock.');
  }
  return { uid, name: staff.name || 'Nurse' };
}

const wholeNumber = (v, min, max) =>
  Number.isInteger(v) && v >= min && v <= max;

function validDay(value) {
  if (!DAY.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

function itemFrom(body) {
  const name = typeof body?.name === 'string' ? body.name.trim() : '';
  const unit = typeof body?.unit === 'string' ? body.unit.trim() : '';
  const expiry = body?.expiryDate ?? null;
  if (name.length < 2 || name.length > 80 || unit.length < 1 || unit.length > 30 ||
      !wholeNumber(body?.reorderLevel, 0, 1000000) ||
      !(expiry === null || (typeof expiry === 'string' && validDay(expiry)))) {
    throw new HttpError(400, 'Enter the drug name, its unit, the re-order level and, if any, the expiry date.');
  }
  return { name, unit, reorderLevel: body.reorderLevel, expiryDate: expiry };
}

async function alertOffice(env, tools, who, item, before, after, logId) {
  const out = before > 0 && after === 0;
  const low = !out && item.reorderLevel > 0 && before > item.reorderLevel &&
    after <= item.reorderLevel;
  if (!out && !low) return { alert: null, notified: 0 };
  const staff = await tools.query(env, '', { from: [{ collectionId: 'staff' }] });
  const people = staff.filter((s) => s.status === 'active' && ALERTED.includes(s.role));
  const body = out
    ? `${item.name} is out of stock.`
    : `${item.name} is running low: ${after} ${item.unit} left (re-order level ${item.reorderLevel}).`;
  const { notified } = await tell(env, tools, people, (person) => ({
    id: `stock_${logId}_${person.id}`.slice(0, 120),
    kind: 'stock_alert',
    title: out ? 'Drug stock-out' : 'Drug stock low',
    body,
    fromUid: who.uid,
    fromName: who.name,
    ref: { type: 'drug_stock', id: item.id },
  }));
  return { alert: out ? 'out' : 'low', notified };
}

async function logLine(env, tools, who, item, change, after, reason) {
  const id = `${Date.now().toString(36)}${crypto.randomUUID().replaceAll('-', '').slice(0, 10)}`;
  await tools.createDocument(env, 'drug_stock_log', id, {
    itemId: item.id, itemName: item.name, change, quantityAfter: after, reason,
    byUid: who.uid, byName: who.name, at: new Date(),
  });
  return id;
}

export async function saveStockItem(request, env, tools) {
  const who = await nurse(request, env, tools);
  const body = await jsonBody(request);
  const fields = itemFrom(body);
  const now = new Date();
  if (body.id === undefined) {
    if (!wholeNumber(body.quantity, 0, 1000000)) {
      throw new HttpError(400, 'Enter the opening quantity.');
    }
    const id = `item_${crypto.randomUUID().replaceAll('-', '').slice(0, 20)}`;
    const item = { ...fields, quantity: body.quantity, updatedBy: who.uid, updatedByName: who.name, updatedAt: now };
    await tools.writeDocument(env, `drug_stock/${id}`, item);
    await logLine(env, tools, who, { id, name: fields.name }, body.quantity, body.quantity, 'Opening stock');
    return json({ id, quantity: body.quantity });
  }
  if (typeof body.id !== 'string' || !ITEM_ID.test(body.id)) {
    throw new HttpError(400, 'That item cannot be found.');
  }
  const current = await tools.read(env, `drug_stock/${body.id}`);
  if (!current) throw new HttpError(404, 'That item cannot be found.');
  await tools.writeDocument(env, `drug_stock/${body.id}`, {
    ...fields, quantity: current.quantity, updatedBy: who.uid, updatedByName: who.name, updatedAt: now,
  });
  await logLine(env, tools, who, { id: body.id, name: fields.name }, 0, current.quantity, 'Item details changed');
  return json({ id: body.id, quantity: current.quantity });
}

export async function adjustStock(request, env, tools) {
  const who = await nurse(request, env, tools);
  const body = await jsonBody(request);
  const reason = typeof body?.reason === 'string' ? body.reason.trim() : '';
  if (typeof body?.itemId !== 'string' || !ITEM_ID.test(body.itemId) ||
      !wholeNumber(body.change, -1000000, 1000000) || body.change === 0 ||
      reason.length < 1 || reason.length > 200) {
    throw new HttpError(400, 'Enter the item, a change that is not zero, and the reason.');
  }
  const current = await tools.read(env, `drug_stock/${body.itemId}`);
  if (!current) throw new HttpError(404, 'That item cannot be found.');
  const after = current.quantity + body.change;
  if (after < 0) throw new HttpError(409, `Only ${current.quantity} ${current.unit} in stock.`);
  await tools.writeDocument(env, `drug_stock/${body.itemId}`, {
    name: current.name, unit: current.unit, reorderLevel: current.reorderLevel,
    expiryDate: current.expiryDate ?? null, quantity: after,
    updatedBy: who.uid, updatedByName: who.name, updatedAt: new Date(),
  });
  const item = { id: body.itemId, name: current.name, unit: current.unit, reorderLevel: current.reorderLevel };
  const logId = await logLine(env, tools, who, item, body.change, after, reason);
  const { alert, notified } = await alertOffice(env, tools, who, item, current.quantity, after, logId);
  return json({ id: body.itemId, quantity: after, alert, notified });
}
