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
import { jsonBody } from './notification_recipients.js';
import { ITEM_ID, alertOffice, itemFrom, json, logLine, nurse, wholeNumber } from './drug_stock_common.js';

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
