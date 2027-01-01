'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, getDocs, collection } = require('firebase/firestore');
const { env, as, anon } = require('./_helpers');

// The Nurse's drug stock: read by the Nurse, Principal level, Registrar and
// Bursar; written by nobody from the app (the Worker writes it).
describe('drug stock', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      const staff = { name: 'Nurse', email: 'nurse@example.com', role: 'staffMember', status: 'active', position: 'Nurse' };
      await setDoc(doc(db, 'staff/nurse1'), { ...staff, roles: ['nurse'] });
      await setDoc(doc(db, 'drug_stock/item1'), { name: 'Paracetamol', unit: 'tablets', quantity: 5, reorderLevel: 10 });
      await setDoc(doc(db, 'drug_stock_log/log1'), { itemId: 'item1', itemName: 'Paracetamol', change: -5, quantityAfter: 0, reason: 'x', byUid: 'nurse1', byName: 'Nurse', at: new Date() });
    });
  });

  for (const uid of ['nurse1', 'principal1', 'deputy1', 'registrar1', 'bursar1']) {
    it(`${uid} can read the stock and its log`, async () => {
      await assertSucceeds(getDoc(doc(as(uid), 'drug_stock/item1')));
      await assertSucceeds(getDocs(collection(as(uid), 'drug_stock')));
      await assertSucceeds(getDoc(doc(as(uid), 'drug_stock_log/log1')));
    });
  }

  for (const uid of ['askari1', 'regasst1', 'registrar2']) {
    it(`${uid} cannot read the stock`, async () => {
      await assertFails(getDoc(doc(as(uid), 'drug_stock/item1')));
      await assertFails(getDoc(doc(as(uid), 'drug_stock_log/log1')));
    });
  }

  it('nobody signed out can read it', async () => {
    await assertFails(getDoc(doc(anon(), 'drug_stock/item1')));
  });

  for (const uid of ['nurse1', 'principal1', 'registrar1', 'bursar1', 'director1']) {
    it(`${uid} cannot write the stock or its log from the app`, async () => {
      await assertFails(setDoc(doc(as(uid), 'drug_stock/item2'), { name: 'X', unit: 'u', quantity: 1, reorderLevel: 0 }));
      await assertFails(updateDoc(doc(as(uid), 'drug_stock/item1'), { quantity: 500 }));
      await assertFails(deleteDoc(doc(as(uid), 'drug_stock/item1')));
      await assertFails(setDoc(doc(as(uid), 'drug_stock_log/log2'), { itemId: 'item1' }));
      await assertFails(deleteDoc(doc(as(uid), 'drug_stock_log/log1')));
    });
  }
});
