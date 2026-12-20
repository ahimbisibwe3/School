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
  writeBatch,
  query,
  where,
  Timestamp,
} = require('firebase/firestore');
const {
  env,
  newPost,
  as,
  anon,
  student,
} = require('./_helpers');

describe('public space (public_posts)', () => {
  const published = (db) =>
    query(collection(db, 'public_posts'), where('status', '==', 'published'));

  it('anyone can read published posts, signed in or not', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'public_posts/pub1')));
    await assertSucceeds(getDocs(published(anon())));
    await assertSucceeds(getDocs(published(as('tutor3'))));
  });

  it('the public cannot read pending posts or list without the published filter', async () => {
    await assertFails(getDoc(doc(anon(), 'public_posts/pend1')));
    await assertFails(getDocs(collection(anon(), 'public_posts')));
    await assertFails(getDoc(doc(as('tutor3'), 'public_posts/pend1')));
  });

  it('the author and moderators can read a pending post', async () => {
    await assertSucceeds(getDoc(doc(as('tutor1'), 'public_posts/pend1')));
    await assertSucceeds(getDoc(doc(as('principal1'), 'public_posts/pend1')));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'public_posts/pend1')));
    await assertFails(getDoc(doc(as('bursar1'), 'public_posts/pend1')));
  });

  it('principal, registrar and bursar publish directly as themselves', async () => {
    await assertSucceeds(setDoc(doc(as('principal1'), 'public_posts/n1'), newPost('principal1', 'Principal', 'principal', 'published')));
    await assertSucceeds(setDoc(doc(as('registrar1'), 'public_posts/n2'), newPost('registrar1', 'Registrar', 'registrar', 'published')));
    await assertSucceeds(setDoc(doc(as('bursar1'), 'public_posts/n3'), newPost('bursar1', 'Bursar', 'bursar', 'published')));
  });

  it('staff cannot spoof their name, role or author, or post as pending', async () => {
    await assertFails(setDoc(doc(as('bursar1'), 'public_posts/s1'), newPost('bursar1', 'The Principal', 'bursar', 'published')));
    await assertFails(setDoc(doc(as('bursar1'), 'public_posts/s2'), newPost('bursar1', 'Bursar', 'principal', 'published')));
    await assertFails(setDoc(doc(as('bursar1'), 'public_posts/s3'), newPost('principal1', 'Bursar', 'bursar', 'published')));
    await assertFails(setDoc(doc(as('bursar1'), 'public_posts/s4'), newPost('bursar1', 'Bursar', 'bursar', 'pending')));
  });

  it('an active tutor posts live under their own name, never as pending', async () => {
    await assertSucceeds(setDoc(doc(as('tutor1'), 'public_posts/t1'), newPost('tutor1', 'T', 'tutor', 'published')));
    await assertFails(setDoc(doc(as('tutor1'), 'public_posts/t2'), newPost('tutor1', 'T', 'tutor', 'pending')));
    await assertFails(setDoc(doc(as('tutor1'), 'public_posts/t3'), newPost('tutor1', 'Someone else', 'tutor', 'published')));
  });

  it('suspended tutors, strangers and signed-out users cannot post', async () => {
    await assertFails(setDoc(doc(as('tutor2'), 'public_posts/x1'), newPost('tutor2', 'S', 'tutor', 'published')));
    await assertFails(setDoc(doc(as('attacker'), 'public_posts/x2'), newPost('attacker', 'A', 'tutor', 'published')));
    await assertFails(setDoc(doc(anon(), 'public_posts/x3'), newPost('tutor1', 'T', 'tutor', 'published')));
    await assertFails(setDoc(doc(as('regasst2'), 'public_posts/x4'), newPost('regasst2', 'RegAsstOff', 'staffMember', 'published')));
  });

  it('posts must be well-formed', async () => {
    const db = as('principal1');
    const ok = (extra) => newPost('principal1', 'Principal', 'principal', 'published', extra);
    await assertFails(setDoc(doc(db, 'public_posts/b1'), ok({ title: 'Hi' })));
    await assertFails(setDoc(doc(db, 'public_posts/b2'), ok({ category: 'spam' })));
    await assertFails(setDoc(doc(db, 'public_posts/b3'), ok({ body: '' })));
    await assertFails(setDoc(doc(db, 'public_posts/b4'), ok({ extra: 1 })));
    await assertFails(setDoc(doc(db, 'public_posts/b5'), ok({ createdAt: new Date(0) })));
    await assertFails(setDoc(doc(db, 'public_posts/b6'), ok({ mediaUrl: 'http://example.com/a.mp4' })));
    await assertSucceeds(setDoc(doc(db, 'public_posts/b7'), ok({ mediaUrl: 'https://example.com/a.mp4' })));
    await assertFails(setDoc(doc(db, 'public_posts/b8'), ok({ imageUrl: 'https://example.com/a.jpg' })));
    await assertFails(setDoc(doc(db, 'public_posts/b9'), ok({ attachments: [] })));
    await assertFails(setDoc(doc(db, 'public_posts/b10'), ok({ attachments: Array(11).fill('a.jpg') })));
  });

  it('events need a date and gallery posts need an image', async () => {
    const db = as('principal1');
    const ok = (extra) => newPost('principal1', 'Principal', 'principal', 'published', extra);
    await assertFails(setDoc(doc(db, 'public_posts/e1'), ok({ category: 'event' })));
    await assertSucceeds(setDoc(doc(db, 'public_posts/e2'), ok({ category: 'event', eventDate: Timestamp.fromDate(new Date('2027-03-01')) })));
    await assertFails(setDoc(doc(db, 'public_posts/g1'), ok({ category: 'gallery' })));
    await assertSucceeds(setDoc(doc(db, 'public_posts/g2'), ok({ category: 'gallery', attachments: ['1_p.jpg'] })));
  });

  it('principal and deputy approve or archive; the registrar and everyone else cannot', async () => {
    const stamp = (uid, status) => ({ status, reviewedBy: uid, reviewedAt: serverTimestamp() });
    await assertSucceeds(updateDoc(doc(as('principal1'), 'public_posts/pend1'), stamp('principal1', 'published')));
    await assertSucceeds(updateDoc(doc(as('deputy1'), 'public_posts/pub1'), stamp('deputy1', 'archived')));
    await assertFails(updateDoc(doc(as('registrar1'), 'public_posts/pend1'), stamp('registrar1', 'published')));
    await assertFails(updateDoc(doc(as('bursar1'), 'public_posts/pend1'), stamp('bursar1', 'published')));
    await assertFails(updateDoc(doc(as('tutor3'), 'public_posts/pend1'), stamp('tutor3', 'published')));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pend1'), stamp('tutor1', 'published')));
  });

  it('an author can withdraw their own post but not publish it or edit it', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'public_posts/pend1'), { status: 'archived' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pend1'), { status: 'published' }));
    await assertFails(updateDoc(doc(as('tutor1'), 'public_posts/pub1'), { title: 'Edited' }));
    await assertFails(updateDoc(doc(as('tutor3'), 'public_posts/pub1'), { status: 'archived' }));
  });

  it('nobody erases a post: it is hidden, never deleted', async () => {
    for (const uid of ['registrar1', 'principal1', 'deputy1', 'tutor1']) {
      await assertFails(deleteDoc(doc(as(uid), 'public_posts/pub1')));
    }
    await assertFails(deleteDoc(doc(anon(), 'public_posts/pend1')));
  });
});

describe('student fees', () => {
  const id = 'PN12345_Y1S1';
  const feePath = `student_fees/${id}`;
  const as = (uid) => env.authenticatedContext(uid).firestore();
  const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });
  const record = (extra = {}) => ({
    paymentNumber: 'PN12345', studentNumber: 'JAN26/U028/MCK/001', name: 'Mary Achieng',
    programType: 'certificateNursing', year: 1, semester: 1,
    tuition: 1000, paid: 0, ...stamp('bursar1'), ...extra,
  });
  const open = (extra = {}, owner = 'JAN26/U028/MCK/001') => {
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, 'fee_numbers/PN12345'), { studentNumber: owner, ...stamp('bursar1') });
    batch.set(doc(db, feePath), record(extra));
    return batch.commit();
  };
  const pay = (amount, paid, { pid = 'p1', method = 'bank' } = {}) => {
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, `${feePath}/payments/${pid}`), {
      amount, method, reference: 'R1', paidAt: serverTimestamp(), recordedBy: 'bursar1', createdAt: serverTimestamp(),
    });
    batch.update(doc(db, feePath), { paid, lastPaymentId: pid, ...stamp('bursar1') });
    return batch.commit();
  };

  const change = (from, to, extra = {}) => ({
    from, to, reason: 'Fee review', recordedBy: 'bursar1', createdAt: serverTimestamp(), ...extra,
  });

  it('the bursar can open a record', async () => {
    await assertSucceeds(open());
  });
  it('rejects a wrong id, money already paid, or extra fields', async () => {
    await assertFails(open({ paymentNumber: 'OTHER1' }));
    await assertFails(open({ paid: 5 }));
    await assertFails(open({ note: 'x' }));
    await assertFails(open({}, 'JAN26/U028/MCK/002'));
    await assertFails(setDoc(doc(as('bursar1'), feePath), record()));
  });
  it('only the bursar writes; only bursar and principal level read', async () => {
    await assertSucceeds(open());
    for (const uid of ['principal1', 'deputy1', 'registrar1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), feePath), { tuition: 1, ...stamp(uid) }));
    }
    await assertSucceeds(getDoc(doc(as('principal1'), feePath)));
    await assertSucceeds(getDocs(collection(as('bursar1'), 'student_fees')));
    for (const uid of ['registrar1', 'askari1']) {
      await assertFails(getDocs(collection(as(uid), 'student_fees')));
    }
    await assertFails(getDocs(collection(as('tutor1'), 'student_fees')));
  });
  it('keeps fee data from anyone signed out', async () => {
    await assertSucceeds(open());
    await assertSucceeds(pay(400, 400));
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, feePath)));
    await assertFails(getDocs(collection(db, `${feePath}/payments`)));
    await assertFails(getDoc(doc(db, 'fee_numbers/PN12345')));
  });
  it('only the registrar side records bio', async () => {
    const bio = (uid) => setDoc(doc(as(uid), 'student_bio/PN12345'),
      { dateOfBirth: '2006-03-14', district: 'Gulu', village: 'Pece',
        primarySchool: 'P', secondarySchool: 'S', ...stamp(uid) });
    await assertSucceeds(bio('registrar1'));
    await assertFails(bio('bursar1'));
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'student_bio/PN12345')));
    await assertFails(getDoc(doc(db, 'fee_attempts/PN12345_2026-01-01')));
  });
  it('lets the bursar change tuition for a whole class at once', async () => {
    const db = as('bursar1');
    const ids = Array.from({ length: 30 }, (_, i) => `CLS${100 + i}`);
    for (const code of ids) {
      const batch = writeBatch(db);
      batch.set(doc(db, `fee_numbers/${code}`), { studentNumber: '', ...stamp('bursar1') });
      batch.set(doc(db, `student_fees/${code}_Y1S1`),
        record({ paymentNumber: code, studentNumber: '' }));
      await assertSucceeds(batch.commit());
    }
    // Each record gets its log entry in the same batch; a batch holds a few
    // students because rules may look at only so many documents.
    for (let i = 0; i < ids.length; i += 4) {
      const bulk = writeBatch(db);
      for (const code of ids.slice(i, i + 4)) {
        bulk.set(doc(db, `student_fees/${code}_Y1S1/tuition_changes/c1`),
          change(1000, 2000));
        bulk.update(doc(db, `student_fees/${code}_Y1S1`),
          { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
      }
      await assertSucceeds(bulk.commit());
    }
  });
  it('logs every tuition change, and a change cannot be made in silence', async () => {
    await assertSucceeds(open());
    const db = as('bursar1');
    // No log entry: refused.
    await assertFails(updateDoc(doc(db, feePath), { tuition: 2000, ...stamp('bursar1') }));
    await assertFails(updateDoc(doc(db, feePath),
      { tuition: 2000, lastTuitionChangeId: 'none', ...stamp('bursar1') }));
    // Wrong old amount, wrong new amount, no reason, someone else's name: refused.
    for (const bad of [change(999, 2000), change(1000, 3000), change(1000, 2000, { reason: '' }),
        change(1000, 2000, { reason: 'x'.repeat(201) }), change(1000, 2000, { recordedBy: 'bursar2' }),
        change(1000, 2000, { extra: 1 })]) {
      const batch = writeBatch(db);
      batch.set(doc(db, `${feePath}/tuition_changes/c1`), bad);
      batch.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
      await assertFails(batch.commit());
    }
    // A log entry alone, or a change to the same amount: refused.
    await assertFails(setDoc(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000)));
    const same = writeBatch(db);
    same.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 1000));
    same.update(doc(db, feePath), { tuition: 1000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertFails(same.commit());
    // The right pair works; the log can then never be edited or deleted.
    const ok = writeBatch(db);
    ok.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000));
    ok.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertSucceeds(ok.commit());
    await assertFails(updateDoc(doc(db, `${feePath}/tuition_changes/c1`), { reason: 'edited' }));
    await assertFails(deleteDoc(doc(db, `${feePath}/tuition_changes/c1`)));
    // Money paid cannot ride along with a tuition change.
    await assertFails(updateDoc(doc(db, feePath),
      { tuition: 3000, paid: 5, lastTuitionChangeId: 'c1', ...stamp('bursar1') }));
  });
  it('the tuition log is read by the bursar side and principal level only', async () => {
    await assertSucceeds(open());
    const db = as('bursar1');
    const batch = writeBatch(db);
    batch.set(doc(db, `${feePath}/tuition_changes/c1`), change(1000, 2000));
    batch.update(doc(db, feePath), { tuition: 2000, lastTuitionChangeId: 'c1', ...stamp('bursar1') });
    await assertSucceeds(batch.commit());
    await assertSucceeds(getDocs(collection(as('principal1'), `${feePath}/tuition_changes`)));
    for (const uid of ['registrar1', 'tutor1', 'askari1']) {
      await assertFails(getDocs(collection(as(uid), `${feePath}/tuition_changes`)));
    }
    await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(),
      `${feePath}/tuition_changes`)));
    for (const uid of ['principal1', 'registrar1', 'tutor1']) {
      const own = as(uid);
      const other = writeBatch(own);
      other.set(doc(own, `${feePath}/tuition_changes/c2`), change(2000, 3000, { recordedBy: uid }));
      other.update(doc(own, feePath), { tuition: 3000, lastTuitionChangeId: 'c2', ...stamp(uid) });
      await assertFails(other.commit());
    }
  });
  it('lets only the registrar set, edit or delete the number format', async () => {
    const path = 'settings/studentNumber';
    const set = (uid, formats = ['##-@@@']) =>
      setDoc(doc(as(uid), path), { formats, ...stamp(uid) });
    for (const uid of ['principal1', 'bursar1']) await assertFails(set(uid));
    await assertFails(set('registrar1', []));
    await assertSucceeds(set('registrar1'));
    await assertSucceeds(set('registrar1', ['###', '@@@']));
    await assertSucceeds(getDoc(doc(as('tutor1'), path)));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), path)));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
    await assertSucceeds(deleteDoc(doc(as('registrar1'), path)));
  });
  it('accepts student numbers in any well-formed shape', async () => {
    await assertSucceeds(open({ studentNumber: '26-0042' }, '26-0042'));
  });
  it('never deletes', async () => {
    await assertSucceeds(open());
    await assertSucceeds(pay(400, 400));
    await assertFails(deleteDoc(doc(as('bursar1'), feePath)));
    await assertFails(deleteDoc(doc(as('bursar1'), `${feePath}/payments/p1`)));
  });
});
