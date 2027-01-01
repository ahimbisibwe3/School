'use strict';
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
  writeBatch,
  query,
  where,
} = require('firebase/firestore');

const {
  env,
  newTimetable,
  ttEdit,
  as,
  anon,
} = require('./_helpers');

describe('staff details edit', () => {
  const details = (uid, fields) => ({
    ...fields,
    updatedAt: serverTimestamp(),
    updatedBy: uid,
  });
  it('the principal can edit a registrar\'s name', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'New Name' })));
  });
  it('the deputy principal can edit a bursar\'s name', async () => {
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'staff/bursar1'), details('deputy1', { name: 'Better Name' })));
  });
  it('a custom-position staff member\'s position title can be changed', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/askari1'), details('principal1', { name: 'Askari One', position: 'Gate Officer' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/askari1'), details('principal1', { position: 'X' })));
  });
  it('a built-in role cannot be given a position title', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', position: 'Boss' })));
  });
  it('email, role and status cannot change in an edit', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', email: 'other@example.com' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', role: 'principal' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'Reg', status: 'suspended' })));
  });
  it('the name must be 2 to 100 characters', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'A' })));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { name: 'x'.repeat(101) })));
  });
  it('updatedBy must be the caller and updatedAt must be the server time', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), { name: 'Reg', updatedAt: serverTimestamp(), updatedBy: 'someoneelse' }));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), { name: 'Reg', updatedAt: new Date(Date.now() - 60000), updatedBy: 'principal1' }));
  });
  it('anyone on the staff adds or corrects their own phone, and only that', async () => {
    const own = (uid, fields) => details(uid, fields);
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'staff/registrar1'), own('registrar1', { phone: '0700000001' })));
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/principal1'), own('principal1', { phone: '0700000002' })));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'staff/deputy1'), own('deputy1', { phone: '0700000003' })));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/director1'), own('director1', { phone: '0700000004' })));
    await assertSucceeds(updateDoc(doc(as('askari1'), 'staff/askari1'), own('askari1', { phone: '0700000005' })));
  });
  it('a phone edit changes nothing else and nobody edits another person\'s phone', async () => {
    // Own record: no other field may ride along.
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', name: 'Renamed' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', role: 'principal' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0700000001', status: 'active', email: 'x@example.com' })));
    // Someone else's record, even by the Principal.
    await assertFails(updateDoc(doc(as('principal1'), 'staff/registrar1'), details('principal1', { phone: '0700000001' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/bursar1'), details('registrar1', { phone: '0700000001' })));
    await assertFails(updateDoc(doc(as('tutor1'), 'staff/registrar1'), details('tutor1', { phone: '0700000001' })));
  });
  it('a phone must be a string of 5 to 15 characters, stamped by the caller and the server', async () => {
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '123' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: '0'.repeat(16) })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), details('registrar1', { phone: 700000001 })));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), { phone: '0700000001', updatedAt: serverTimestamp(), updatedBy: 'someoneelse' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/registrar1'), { phone: '0700000001', updatedAt: new Date(Date.now() - 60000), updatedBy: 'registrar1' }));
  });
  it('suspended staff cannot change their phone', async () => {
    await assertFails(updateDoc(doc(as('registrar2'), 'staff/registrar2'), details('registrar2', { phone: '0700000001' })));
  });
  it('nobody edits the principal\'s record, and nobody edits their own', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/principal1'), details('principal1', { name: 'Me' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/principal1'), details('deputy1', { name: 'Hacked' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy1'), details('deputy1', { name: 'Me' })));
  });
  it('only the principal can edit the deputy principal\'s record', async () => {
    await assertSucceeds(updateDoc(doc(as('principal1'), 'staff/deputy1'), details('principal1', { name: 'Deputy Renamed' })));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy2'), details('deputy1', { name: 'Other Deputy' })));
  });
});
