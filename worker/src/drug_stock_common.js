// Part of drug_stock.js: split out so each file stays short. drug_stock.js re-exports it.
import { HttpError } from './common.js';
import { bearerToken } from './notification_recipients.js';
import { tell } from './approval_events_tell.js';

export const ITEM_ID = /^[A-Za-z0-9_-]{8,60}$/;

const DAY = /^\d{4}-\d{2}-\d{2}$/;

const ALERTED = ['principal', 'deputyPrincipal', 'bursar'];

export const json = (data) => new Response(JSON.stringify(data), {
  headers: { 'Content-Type': 'application/json' },
});

export async function nurse(request, env, tools) {
  const uid = await tools.verifyIdToken(bearerToken(request), env.FIREBASE_PROJECT_ID);
  const staff = await tools.read(env, `staff/${uid}`);
  const roles = Array.isArray(staff?.roles) ? staff.roles : [];
  if (staff?.status !== 'active' || staff.role !== 'staffMember' || !roles.includes('nurse')) {
    throw new HttpError(403, 'Only the Nurse can change the drug stock.');
  }
  return { uid, name: staff.name || 'Nurse' };
}

export const wholeNumber = (v, min, max) =>
  Number.isInteger(v) && v >= min && v <= max;

function validDay(value) {
  if (!DAY.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

export function itemFrom(body) {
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

export async function logLine(env, tools, who, item, change, after, reason) {
  const id = `${Date.now().toString(36)}${crypto.randomUUID().replaceAll('-', '').slice(0, 10)}`;
  await tools.createDocument(env, 'drug_stock_log', id, {
    itemId: item.id, itemName: item.name, change, quantityAfter: after, reason,
    byUid: who.uid, byName: who.name, at: new Date(),
  });
  return id;
}

export async function alertOffice(env, tools, who, item, before, after, logId) {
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
