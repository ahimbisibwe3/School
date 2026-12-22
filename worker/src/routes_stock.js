// Drug stock routes (the Nurse).

import { HttpError } from './common.js';
import { adjustStock, saveStockItem } from './drug_stock.js';
import { notificationTools } from './route_tools.js';

export function stockRoute(request, env, pathname) {
  if (pathname !== '/stock/items' && pathname !== '/stock/adjust') return null;
  if (request.method !== 'POST') throw new HttpError(405, 'Method not allowed.');
  return pathname === '/stock/items'
    ? saveStockItem(request, env, notificationTools)
    : adjustStock(request, env, notificationTools);
}
