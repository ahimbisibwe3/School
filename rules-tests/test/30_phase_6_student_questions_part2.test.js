'use strict';
const path = require('path');
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  serverTimestamp,
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
  student,
} = require('./_helpers');

describe('admission applications', () => {
  it('are reached through the Worker only, never by an app', async () => {
    for (const path of ['admission_applications/a1', 'admission_submissions/a1',
      'admission_references/CONFIGSCH-2026-000001', 'admission_transactions/mtn_TX1',
      'admission_settings/payment']) {
      for (const context of [env.unauthenticatedContext(),
        env.authenticatedContext('registrar1')]) {
        await assertFails(getDoc(doc(context.firestore(), path)));
        await assertFails(setDoc(doc(context.firestore(), path), { status: 'submitted' }));
      }
    }
  });
});
