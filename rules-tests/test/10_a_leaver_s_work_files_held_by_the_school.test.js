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

describe('Subject topics: tutors share a subject by topic', () => {
  const topics = ['Anatomy', 'Physiology'];
  const subjectTopics = (list) => env.withSecurityRulesDisabled((ctx) =>
    updateDoc(doc(ctx.firestore(), 'subjects/s1'), { topics: list }));
  const assign = (tutorId, list) => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `tutor_assignments/${tutorId}_s1`),
      { tutorId, subjectId: 's1', ...(list ? { topics: list } : {}) }));
  const upload = (uid, id, extra = {}) => setDoc(doc(as(uid), `content_items/${id}`), {
    subjectId: 's1', category: 'Notes', fileName: 'n.pdf',
    fileUrl: 'https://example.com/n.pdf', storagePath: 'subjects/s1/content/n.pdf',
    isArchived: false, uploadedByTutorId: uid, ...extra,
  });

  it('only the registrar side gives a subject its topics', async () => {
    await assertSucceeds(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics }));
    await assertSucceeds(updateDoc(doc(as('regasst1'), 'subjects/s1'), { topics: ['Anatomy'] }));
    for (const uid of ['principal1', 'deputy1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'subjects/s1'), { topics }));
    }
    await assertFails(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics: 'Anatomy' }));
    await assertFails(updateDoc(doc(as('registrar1'), 'subjects/s1'), { topics: Array(51).fill('T') }));
  });

  it('a tutor is given the whole subject or topics from its list', async () => {
    await subjectTopics(topics);
    const db = as('registrar1');
    const set = (id, fields) => setDoc(doc(db, `tutor_assignments/${id}_s1`),
      { tutorId: id, subjectId: 's1', ...fields });
    await assertSucceeds(set('tutor3', { topics: ['Anatomy'] }));
    await assertSucceeds(set('tutor1', { topics: ['Anatomy', 'Physiology'] }));
    await assertSucceeds(set('tutor1', { topics: [] }));
    await assertSucceeds(set('tutor1', {}));
    await assertFails(set('tutor3', { topics: ['Biology'] }));
    await assertFails(set('tutor3', { topics: 'Anatomy' }));
    await assertFails(setDoc(doc(as('principal1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1', topics: ['Anatomy'] }));
  });

  it('a subject with no topics accepts no topic assignment', async () => {
    await assertFails(setDoc(doc(as('registrar1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1', topics: ['Anatomy'] }));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'tutor_assignments/tutor3_s1'),
      { tutorId: 'tutor3', subjectId: 's1' }));
  });

  it('a tutor given the whole subject uploads with any listed topic, or none', async () => {
    await subjectTopics(topics);
    await assertSucceeds(upload('tutor1', 'w1'));
    await assertSucceeds(upload('tutor1', 'w2', { topic: 'Anatomy' }));
    await assertFails(upload('tutor1', 'w3', { topic: 'Biology' }));
    await assertFails(upload('tutor1', 'w4', { topic: 7 }));
  });

  it('two tutors share a subject: each uploads only into their own topics', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Physiology']);
    await assign('tutor3', ['Anatomy']);
    await assertSucceeds(upload('tutor1', 'p1', { topic: 'Physiology' }));
    await assertFails(upload('tutor1', 'p2', { topic: 'Anatomy' }));
    await assertFails(upload('tutor1', 'p3'));
    await assertSucceeds(upload('tutor3', 'a1', { topic: 'Anatomy' }));
    await assertFails(upload('tutor3', 'a2', { topic: 'Physiology' }));
    await assertFails(upload('tutor3', 'a3'));
  });

  it('a tutor covering two topics may use either; the registrar uploads under any listed topic', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Anatomy', 'Physiology']);
    await assertSucceeds(upload('tutor1', 'b1', { topic: 'Anatomy' }));
    await assertSucceeds(upload('tutor1', 'b2', { topic: 'Physiology' }));
    await assertSucceeds(upload('registrar1', 'b3', { topic: 'Anatomy' }));
    await assertFails(upload('registrar1', 'b4', { topic: 'Biology' }));
  });

  it('a tutor cannot move a file to another topic', async () => {
    await subjectTopics(topics);
    await assign('tutor1', ['Anatomy', 'Physiology']);
    await assertSucceeds(upload('tutor1', 'm1', { topic: 'Anatomy' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'content_items/m1'), { topic: 'Physiology' }));
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'content_items/m1'), { description: 'Week 1' }));
  });
});
