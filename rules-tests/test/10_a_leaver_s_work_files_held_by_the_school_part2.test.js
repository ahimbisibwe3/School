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
  it('an ordinary file that is not held cannot be reassigned', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'tutor_assignments/tutor3_s1'), { tutorId: 'tutor3', subjectId: 's1' });
    });
    await assertFails(updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor3')));
  });
  it('only the registrar (or an assistant, see Phase 5) hands work over, not the principal, deputy or others', async () => {
    await heldFile();
    for (const uid of ['principal1', 'deputy1', 'bursarasst1', 'bursar1', 'tutor3']) {
      await assertFails(updateDoc(doc(as(uid), 'content_items/existing1'), handOver(uid, 'tutor3')));
    }
  });
  it('after a handover the new tutor owns the file and the old one does not', async () => {
    await heldFile();
    await updateDoc(doc(as('registrar1'), 'content_items/existing1'), handOver('registrar1', 'tutor3'));
    await assertSucceeds(updateDoc(doc(as('tutor3'), 'content_items/existing1'), { isArchived: true }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { isArchived: false }));
    await assertFails(deleteDoc(doc(as('tutor1'), 'content_items/existing1')));
  });
  it('a tutor can archive and re-describe their own file but cannot give it away', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { isArchived: true }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { description: 'Week 1' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { uploadedByTutorId: 'tutor3' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/existing1'), { fileName: 'other.pdf' }));
  });
});
