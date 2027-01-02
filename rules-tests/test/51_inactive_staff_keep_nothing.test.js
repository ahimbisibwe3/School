'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc } = require('firebase/firestore');

const { env, as } = require('./_helpers');

describe('suspended or terminated staff keep no access of their own', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      for (const uid of ['tutor1', 'tutor2']) {
        await setDoc(doc(db, `notices/n_${uid}`), { toUid: uid, readAt: null });
        await setDoc(doc(db, `public_posts/p_${uid}`), { authorId: uid, status: 'published' });
        await setDoc(doc(db, `public_posts/h_${uid}`), { authorId: uid, status: 'archived' });
        await setDoc(doc(db, `public_posts/p_${uid}/versions/1`), { title: 'Old' });
        await setDoc(doc(db, `tutor_assignments/${uid}_s1`), { tutorId: uid, subjectId: 's1' });
      }
    });
  });

  const own = (uid) => [
    `notices/n_${uid}`, `public_posts/h_${uid}`,
    `public_posts/p_${uid}/versions/1`, `tutor_assignments/${uid}_s1`,
  ];

  it('an active person reads their own things', async () => {
    for (const path of own('tutor1')) await assertSucceeds(getDoc(doc(as('tutor1'), path)));
  });

  it('a suspended person reads, changes and removes none of them', async () => {
    const db = as('tutor2');
    for (const path of own('tutor2')) await assertFails(getDoc(doc(db, path)));
    await assertFails(deleteDoc(doc(db, 'notices/n_tutor2')));
    await assertFails(updateDoc(doc(db, 'public_posts/p_tutor2'), { status: 'archived' }));
  });
});
