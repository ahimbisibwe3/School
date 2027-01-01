'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

const {
  env,
  subject,
  as,
  anon,
} = require('./_helpers');

describe('a leaver\'s work (files held by the school, then handed over)', () => {
  const hold = (tutorId, extra = {}) => ({
    heldBySchool: true,
    formerTutorId: tutorId,
    formerTutorName: 'T',
    heldAt: serverTimestamp(),
    ...extra,
  });
  const handOver = (uid, toTutor, extra = {}) => ({
    uploadedByTutorId: toTutor,
    heldBySchool: false,
    handedOverAt: serverTimestamp(),
    handedOverBy: uid,
    ...extra,
  });
  const heldFile = async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'content_items/existing1'), {
        heldBySchool: true, formerTutorId: 'tutor1', formerTutorName: 'T', heldAt: new Date(),
      });
      await setDoc(doc(ctx.firestore(), 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' });
    });
  };
  it('the principal and deputy can mark a tutor\'s file as held, and nothing else', async () => {
    const file = (uid) => doc(as(uid), 'content_items/existing1');
    await assertFails(updateDoc(file('principal1'), { isArchived: true }));
    await assertFails(updateDoc(file('principal1'), hold('tutor1', { fileName: 'x.pdf' })));
    await assertFails(updateDoc(file('principal1'), hold('tutor3')));
    await assertFails(updateDoc(file('principal1'), hold('tutor1', { heldAt: new Date(Date.now() - 60000) })));
    await assertFails(updateDoc(file('principal1'), { uploadedByTutorId: 'tutor3' }));
    await assertSucceeds(updateDoc(file('principal1'), hold('tutor1')));
    // A file can be held only once, so release it before the deputy's turn.
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'content_items/existing1'), { heldBySchool: false });
    });
    await assertSucceeds(updateDoc(file('deputy1'), hold('tutor1')));
  });
  it('a leaving tutor can hand only their own files to the school', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'content_items/existing1'), hold('tutor1')));
  });
  it('other tutors, the bursar and strangers cannot hold a tutor\'s file', async () => {
    for (const uid of ['tutor3', 'tutor2', 'bursar1', 'askari1']) {
      await assertFails(updateDoc(doc(as(uid), 'content_items/existing1'), hold('tutor1')));
    }
    await assertFails(updateDoc(doc(anon(), 'content_items/existing1'), hold('tutor1')));
  });
  it('once held, the old tutor can no longer change, archive or delete the file', async () => {
    await heldFile();
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { isArchived: true }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { heldBySchool: false }));
    await assertFails(deleteDoc(doc(as('tutor1'), 'content_items/existing1')));
    await assertFails(updateDoc(doc(as('principal1'), 'content_items/existing1'), hold('tutor1')));
  });
  it('a signed-in tutor can still read a held file, a signed-out visitor cannot', async () => {
    await heldFile();
    await assertSucceeds(getDoc(doc(as('tutor1'), 'content_items/existing1')));
    await assertFails(getDoc(doc(anon(), 'content_items/existing1')));
  });
  it('the registrar hands a held file to an active tutor assigned to its subject', async () => {
    await heldFile();
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor3')));
  });
  it('an assistant hands a held file over while the Registrar\'s Auto-verify is on, not when it is off', async () => {
    await heldFile();
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar: false });
    });
    await assertFails(updateDoc(doc(as('regasst1'), 'content_items/existing1'), handOver('regasst1', 'tutor3')));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { registrar: true });
    });
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'content_items/existing1'), handOver('regasst1', 'tutor3')));
  });
  it('a handover must go to an active tutor assigned to that subject, and only from held', async () => {
    await heldFile();
    await assertFails(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor2')));
    await assertFails(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'someone-else')));
    await assertFails(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor3', { fileName: 'x.pdf' })));
    await assertFails(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor3', { handedOverBy: 'principal1' })));
  });
});
