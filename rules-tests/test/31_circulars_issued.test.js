'use strict';

const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
const { as } = require('./_helpers');
const { stamp, seed, autoVerifyOff, KEY } = require('./_circular_fixtures');

describe('circulars: a student is given his own circular', () => {
  const path = 'circular_issued/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN12345';
  const built = (uid, extra = {}) => ({
    semester: '20270105-1432-class-diplomaExtensionNursing-Y1S2',
    paymentNumber: 'PN12345',
    kind: 'built',
    classKey: KEY,
    snapshot: { title: 'January 2027', class: { total: 1280000 } },
    issuedAt: serverTimestamp(),
    corrections: [],
    ...stamp(uid),
    ...extra,
  });
  const uploaded = (uid, extra = {}) => built(uid, {
    kind: 'file',
    snapshot: undefined,
    file: {
      name: 'circular.pdf',
      key: 'circulars/20270105-1432-class-diplomaExtensionNursing-Y1S2/PN12345/circular.pdf',
      contentType: 'application/pdf',
      size: 5000,
    },
    ...extra,
  });
  const noUndefined = (o) => Object.fromEntries(
    Object.entries(o).filter(([, v]) => v !== undefined),
  );

  it('is given only once the circular is published', async () => {
    await seed();
    await assertFails(setDoc(doc(as('bursar1'), path), built('bursar1')));
    await seed('published');
    await assertSucceeds(setDoc(doc(as('bursar1'), path), built('bursar1')));
  });

  it('a draft snapshot with free-form bio rows and removed parts is accepted', async () => {
    await seed('published');
    await assertSucceeds(setDoc(doc(as('bursar1'), path), built('bursar1', {
      snapshot: {
        title: 'January 2027',
        class: { total: 1280000 },
        bio: [{ label: 'Clan', value: 'Acholi' }, { label: 'District', value: 'Gulu' }],
        hidden: ['fees', 'before'],
      },
    })));
  });

  it('can be an uploaded file, but the file must sit under the student', async () => {
    await seed('published');
    const db = as('bursar1');
    await assertSucceeds(setDoc(doc(db, path), noUndefined(uploaded('bursar1'))));
    await assertFails(setDoc(doc(db, 'circular_issued/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN99999'), noUndefined(
      uploaded('bursar1', { paymentNumber: 'PN99999' }),
    )));
  });

  it('a Bursar assistant gives it while Auto-verify is on, not when off', async () => {
    await seed('published');
    await assertSucceeds(setDoc(doc(as('bursarasst1'), path), built('bursarasst1')));
    await autoVerifyOff('bursar');
    await assertFails(setDoc(
      doc(as('bursarasst1'), 'circular_issued/20270105-1432-class-diplomaExtensionNursing-Y1S2_PN22222'),
      built('bursarasst1', { paymentNumber: 'PN22222' }),
    ));
  });

  it('a correction adds exactly one log entry and keeps the date given', async () => {
    await seed('published');
    const db = as('bursar1');
    await setDoc(doc(db, path), built('bursar1'));
    const log = { at: '2027-01-05T09:00:00.000Z', by: 'bursar1', reason: 'wrong tuition', previous: {} };
    await assertSucceeds(setDoc(doc(db, path), {
      ...built('bursar1'), corrections: [log], issuedAt: (await getDoc(doc(db, path))).data().issuedAt,
    }));
    // No log entry, or two at once, is refused.
    const current = (await getDoc(doc(db, path))).data();
    await assertFails(setDoc(doc(db, path), { ...built('bursar1'), issuedAt: current.issuedAt }));
    await assertFails(setDoc(doc(db, path), {
      ...built('bursar1'), issuedAt: current.issuedAt, corrections: [log, log, log],
    }));
  });

  it('is never deleted, and only fee staff can read it', async () => {
    await seed('published');
    await setDoc(doc(as('bursar1'), path), built('bursar1'));
    await assertFails(deleteDoc(doc(as('bursar1'), path)));
    await assertSucceeds(getDoc(doc(as('bursar1'), path)));
    await assertFails(getDoc(doc(as('tutor1'), path)));
  });
});
