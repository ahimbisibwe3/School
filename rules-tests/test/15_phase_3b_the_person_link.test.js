'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc } = require('firebase/firestore');
const {
  env,
  admitStudent,
  as,
} = require('./_helpers');

describe('Phase 3b: the person link', () => {
  const r = () => as('registrar1');
  const admit = (extra = {}) => ({
    admissionNumber: 'ADM-JULY26-DNE-024', name: 'New', status: 'active',
    intake: 'JULY26', ...extra,
  });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'intakes/JULY26'), { label: 'JULY26', admissionOpen: true, uhpabVerified: false, sets: {} });
      await setDoc(doc(db, 'students/p1'), { personId: 'p1', admissionNumber: 'ADM-JULY25-DNE-001', name: 'Old', status: 'archived', intake: 'JULY26' });
      await setDoc(doc(db, 'students/p2'), { personId: 'p1', admissionNumber: 'ADM-JAN26-DNE-005', name: 'Old', status: 'active', intake: 'JULY26' });
    });
  });

  it('a new person\'s ID is the ID of their first record', async () => {
    await assertSucceeds(admitStudent(doc(r(), 'students/n1'), admit({ personId: 'n1' })));
    await assertFails(admitStudent(doc(r(), 'students/n2'), admit({ personId: 'n1x' })));
    await assertFails(admitStudent(doc(r(), 'students/n3'), admit()));
    await assertFails(admitStudent(doc(r(), 'students/n4'), admit({ personId: 7 })));
  });

  it('a returning person gets a new record under the same ID', async () => {
    await assertSucceeds(admitStudent(doc(r(), 'students/n5'), admit({ personId: 'p1' })));
  });

  it('a link must point at a person\'s first record', async () => {
    // Nobody has this ID.
    await assertFails(admitStudent(doc(r(), 'students/n6'), admit({ personId: 'nobody' })));
    // p2 is a later record of person p1, not the first one.
    await assertFails(admitStudent(doc(r(), 'students/n7'), admit({ personId: 'p2' })));
  });

  it('only the Registrar (or an assistant, see below) admits, and the person never changes', async () => {
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'tutor1']) {
      await assertFails(admitStudent(doc(as(uid), 'students/n8'), admit({ personId: 'n8' })));
    }
    await assertFails(updateDoc(doc(r(), 'students/p2'), { personId: 'p2' }));
    await assertFails(updateDoc(doc(as('regasst1'), 'students/p2'), { personId: 'p2' }));
    await assertSucceeds(updateDoc(doc(r(), 'students/p2'), { name: 'Renamed' }));
  });
});
