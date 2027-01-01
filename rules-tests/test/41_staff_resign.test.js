'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, serverTimestamp } = require('firebase/firestore');
const { env, as } = require('./_helpers');

// Custom-position staff resign from their own record, the way a tutor does.
// The Directors, Principal, Deputy, Registrar and Bursar do not leave this way.
describe('custom staff resigning', () => {
  const resign = (uid, extra = {}) => ({
    status: 'terminated', terminatedAt: serverTimestamp(), terminatedBy: uid,
    terminationReason: 'resigned', ...extra,
  });
  const own = (uid, data) => updateDoc(doc(as(uid), `staff/${uid}`), data);

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'staff/tutres1'), {
        name: 'Tess', email: 'tess@example.com', role: 'staffMember', status: 'active',
        position: 'Tutor', roles: ['tutor'],
      });
      await setDoc(doc(ctx.firestore(), 'tutor_assignments/tutres1_s1'), { tutorId: 'tutres1', subjectId: 's1' });
      await setDoc(doc(ctx.firestore(), 'topic_progress/p1'), {
        subjectId: 's1', topic: 'Heart', percent: 40, updatedBy: 'x', updatedAt: new Date(),
      });
    });
  });

  it('a custom staff member, an assistant and a tutor-role member can resign', async () => {
    for (const uid of ['askari1', 'regasst1', 'bursarasst1', 'publisher1', 'tutres1']) {
      await assertSucceeds(own(uid, resign(uid)));
    }
  });

  it('needs a sign-in from the last five minutes', async () => {
    const old = env.authenticatedContext('askari1', {
      auth_time: Math.floor(Date.now() / 1000) - 3600,
    }).firestore();
    await assertFails(updateDoc(doc(old, 'staff/askari1'), resign('askari1')));
    await assertSucceeds(own('askari1', resign('askari1')));
  });

  it('a note up to 500 letters is allowed, more is not', async () => {
    await assertFails(own('askari1', resign('askari1', { terminationNote: 'x'.repeat(501) })));
    await assertSucceeds(own('askari1', resign('askari1', { terminationNote: 'Moving away' })));
  });

  it('the Directors, Principal, Deputy, Registrar and Bursar cannot resign this way', async () => {
    for (const uid of ['director1', 'director2', 'principal1', 'deputy1', 'registrar1', 'bursar1']) {
      await assertFails(own(uid, resign(uid)));
    }
  });

  it('only the person themselves, only as resigned, and nothing else changes', async () => {
    // Someone else's record.
    await assertFails(updateDoc(doc(as('askari1'), 'staff/regasst1'), resign('askari1')));
    // Another reason, a wrong stamp, extra fields, or not terminating.
    await assertFails(own('askari1', resign('askari1', { terminationReason: 'dismissed' })));
    await assertFails(own('askari1', resign('askari1', { terminatedBy: 'someone' })));
    await assertFails(own('askari1', resign('askari1', { terminatedAt: new Date() })));
    await assertFails(own('askari1', resign('askari1', { roles: [] })));
    await assertFails(own('askari1', resign('askari1', { role: 'registrar' })));
    await assertFails(own('askari1', resign('askari1', { status: 'suspended' })));
  });

  it('a suspended member cannot resign, and a resigned one cannot do it twice', async () => {
    await assertFails(own('regasst2', resign('regasst2')));
    await assertSucceeds(own('askari1', resign('askari1')));
    await assertFails(own('askari1', resign('askari1')));
  });

  it('a tutor who resigns loses what tutors read, at once', async () => {
    await assertSucceeds(getDoc(doc(as('tutres1'), 'topic_progress/p1')));
    await assertSucceeds(own('tutres1', resign('tutres1')));
    await assertFails(getDoc(doc(as('tutres1'), 'topic_progress/p1')));
  });
});
