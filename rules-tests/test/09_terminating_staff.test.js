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
  writeBatch,
  query,
  where,
  serverTimestamp,
} = require('firebase/firestore');
const {
  env,
  subject,
  statusChange,
  staffTerminate,
  tutorTerminate,
  tutorSelfEnd,
  reinstate,
  as,
  seedTerminated,
  staffReinstate,
} = require('./_helpers');

describe('terminating staff', () => {
  it('only the Leading Director terminates custom staff, with a reason', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/askari1'), staffTerminate('director1', 'resigned', { terminationNote: 'Gross misconduct' })));
  });

  it('the Registrar and the Bursar cannot be terminated by one person, even the Leading Director', async () => {
    await assertFails(updateDoc(doc(as('director1'), 'staff/bursar1'), staffTerminate('director1', 'dismissed')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/registrar2'), staffTerminate('director1', 'leftAndAbsent')));
  });

  // Executes a proposal with the given approvals, as the Leading Director.
  const terminateByProposal = async (uid, role, approvals) => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'director_roster/current'), { uids: ['director1', 'director2'] });
      await setDoc(doc(db, 'staff_terminations/t1'), {
        staffUid: uid, role, reason: 'dismissed', note: '', approvals,
        state: 'open', createdBy: 'director1', createdAt: new Date(),
      });
    });
    const db = as('director1');
    const batch = writeBatch(db);
    batch.update(doc(db, `staff/${uid}`), staffTerminate('director1', 'dismissed', { terminationProposal: 't1' }));
    batch.update(doc(db, 'staff_terminations/t1'), { state: 'executed', closedAt: serverTimestamp() });
    return batch.commit();
  };

  it('the Registrar or the Bursar is terminated only once every Director has approved', async () => {
    await assertFails(terminateByProposal('bursar1', 'bursar', ['director1']));
    await assertSucceeds(terminateByProposal('bursar1', 'bursar', ['director1', 'director2']));
    await assertSucceeds(terminateByProposal('registrar2', 'registrar', ['director1', 'director2']));
  });

  it('the Principal, the Deputy and other Directors cannot terminate staff', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/bursar1'), staffTerminate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/askari1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/bursar1'), staffTerminate('director2')));
    await assertFails(updateDoc(doc(as('registrar1'), 'staff/regasst1'), staffTerminate('registrar1')));
  });

  it('a termination needs a valid reason, a true stamp and nothing extra', async () => {
    const db = as('director1');
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('director1', 'terminated')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'because')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), { ...staffTerminate('director1'), terminatedBy: 'deputy1' }));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), { ...staffTerminate('director1'), terminatedAt: new Date(Date.now() - 60000) }));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'other', { terminationNote: 'x'.repeat(501) })));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), staffTerminate('director1', 'other', { role: 'registrar' })));
  });

  it('nobody terminates the deputy on their own, the principal included; nobody terminates the principal or themselves', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'staff/deputy1'), staffTerminate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/deputy1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/principal1'), staffTerminate('deputy1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/principal1'), staffTerminate('principal1')));
  });

  it('registrars, bursars, custom staff and tutors cannot terminate anyone', async () => {
    for (const uid of ['registrar1', 'bursar1', 'askari1', 'regasst1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/askari1'), staffTerminate(uid)));
    }
  });

  it('a terminated person cannot be moved straight to suspended', async () => {
    await seedTerminated();
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_bursar'), statusChange('principal1', 'suspended')));
  });

  it('a terminated registrar loses every power at once, but can read their own record', async () => {
    await assertSucceeds(terminateByProposal('registrar1', 'registrar', ['director1', 'director2']));
    await assertFails(setDoc(doc(as('registrar1'), 'subjects/late1'), subject));
    await assertSucceeds(getDoc(doc(as('registrar1'), 'staff/registrar1')));
  });
});

describe('who suspends whom', () => {
  it('suspending needs a sign-in from the last five minutes', async () => {
    const by = 'director1';
    const stale = env.authenticatedContext(by, { auth_time: Math.floor(Date.now() / 1000) - 3600 }).firestore();
    const fresh = env.authenticatedContext(by, { auth_time: Math.floor(Date.now() / 1000) - 10 }).firestore();
    await assertFails(updateDoc(doc(stale, 'staff/askari1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(fresh, 'staff/askari1'), statusChange(by, 'suspended')));
  });

  it('the Leading Director suspends and reactivates the Deputy, Registrar, Bursar and other staff', async () => {
    const by = 'director1';
    const db = as(by);
    await assertSucceeds(updateDoc(doc(db, 'staff/deputy1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/bursar1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/askari1'), statusChange(by, 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar2'), statusChange(by, 'active')));
  });

  it('a Director who is not leading cannot suspend anyone', async () => {
    const db = as('director2');
    await assertFails(updateDoc(doc(db, 'staff/deputy1'), statusChange('director2', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/registrar1'), statusChange('director2', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('director2', 'suspended')));
  });

  it('a suspended Director cannot suspend anyone', async () => {
    await assertFails(updateDoc(doc(as('director3'), 'staff/bursar1'), statusChange('director3', 'suspended')));
  });

  it('only the Leading Director suspends the Principal, and nobody else suspends a Director through this path', async () => {
    await assertFails(updateDoc(doc(as('director2'), 'staff/principal1'), statusChange('director2', 'suspended')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/principal1'), statusChange('director1', 'suspended')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/director1'), statusChange('director2', 'suspended')));
  });

  it('the Principal suspends the Registrar, Bursar and other staff, but not the Deputy', async () => {
    const db = as('principal1');
    await assertFails(updateDoc(doc(db, 'staff/deputy1'), statusChange('principal1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/registrar1'), statusChange('principal1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/askari1'), statusChange('principal1', 'suspended')));
  });

  it('the Registrar suspends and reactivates his own assistants only', async () => {
    const db = as('registrar1');
    await assertSucceeds(updateDoc(doc(db, 'staff/regasst1'), statusChange('registrar1', 'suspended')));
    await assertSucceeds(updateDoc(doc(db, 'staff/regasst2'), statusChange('registrar1', 'active')));
    await assertFails(updateDoc(doc(db, 'staff/bursarasst1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/askari1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/bursar1'), statusChange('registrar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/regasst1'), staffTerminate('registrar1')));
  });

  it('the Bursar suspends and reactivates his own assistants only', async () => {
    const db = as('bursar1');
    await assertSucceeds(updateDoc(doc(db, 'staff/bursarasst1'), statusChange('bursar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/regasst1'), statusChange('bursar1', 'suspended')));
    await assertFails(updateDoc(doc(db, 'staff/registrar1'), statusChange('bursar1', 'suspended')));
  });

  it('an assistant cannot suspend anyone', async () => {
    await assertFails(updateDoc(doc(as('regasst1'), 'staff/askari1'), statusChange('regasst1', 'suspended')));
    await assertFails(updateDoc(doc(as('bursarasst1'), 'staff/bursarasst1'), statusChange('bursarasst1', 'suspended')));
  });

  it('the Registrar and Bursar list only their own assistants; Directors read all staff', async () => {
    await assertSucceeds(getDocs(query(collection(as('registrar1'), 'staff'), where('roles', 'array-contains', 'registrarAssistant'))));
    await assertSucceeds(getDocs(query(collection(as('bursar1'), 'staff'), where('roles', 'array-contains', 'bursarAssistant'))));
    await assertFails(getDocs(query(collection(as('registrar1'), 'staff'), where('roles', 'array-contains', 'bursarAssistant'))));
    await assertFails(getDocs(collection(as('registrar1'), 'staff')));
    await assertSucceeds(getDocs(collection(as('director2'), 'staff')));
    await assertSucceeds(getDoc(doc(as('director2'), 'staff/askari1')));
  });

  it('any Director suspends and reactivates a tutor', async () => {
    await assertSucceeds(updateDoc(doc(as('director2'), 'tutors/tutor1'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(as('director1'), 'tutors/tutor2'), { status: 'active' }));
  });
});

describe('reinstating and clearing staff', () => {
  beforeEach(seedTerminated);

  it('only the Leading Director reinstates a terminated person', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/gone_bursar'), staffReinstate('director1')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'staff/gone_registrar'), staffReinstate('director1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_bursar'), staffReinstate('principal1')));
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/gone_registrar'), staffReinstate('deputy1')));
    await assertFails(updateDoc(doc(as('director2'), 'staff/gone_registrar'), staffReinstate('director2')));
  });

  it('a terminated deputy stays terminated: neither the deputy nor the principal reinstates them', async () => {
    await assertFails(updateDoc(doc(as('deputy1'), 'staff/gone_deputy'), staffReinstate('deputy1')));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/gone_deputy'), staffReinstate('principal1')));
    await assertFails(updateDoc(doc(as('director1'), 'staff/gone_deputy'), staffReinstate('director1')));
  });

  it('nobody else reinstates, and an active person cannot be "reinstated"', async () => {
    for (const uid of ['registrar1', 'bursar1', 'askari1', 'tutor1']) {
      await assertFails(updateDoc(doc(as(uid), 'staff/gone_bursar'), staffReinstate(uid)));
    }
    await assertFails(updateDoc(doc(as('principal1'), 'staff/bursar1'), staffReinstate('principal1')));
  });

  it('only a terminated record can be cleared, and only by the principal or deputy', async () => {
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'staff/gone_bursar')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'staff/gone_registrar')));
    await assertFails(deleteDoc(doc(as('registrar1'), 'staff/gone_bursar')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'staff/gone_registrar')));
  });

  it('only the principal clears a terminated deputy; the principal record is never cleared', async () => {
    await assertFails(deleteDoc(doc(as('deputy1'), 'staff/gone_deputy')));
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'staff/gone_deputy')));
    await assertFails(deleteDoc(doc(as('principal1'), 'staff/principal1')));
  });
});

describe('terminating, reinstating and clearing tutors', () => {
  it('the registrar suspends and reactivates a tutor but cannot terminate, reinstate or clear', async () => {
    await seedTerminated();
    const db = as('registrar1');
    await assertSucceeds(updateDoc(doc(db, 'tutors/tutor1'), { status: 'suspended' }));
    await assertSucceeds(updateDoc(doc(db, 'tutors/tutor2'), { status: 'active' }));
    await assertFails(updateDoc(doc(db, 'tutors/tutor3'), tutorTerminate('registrar1')));
    await assertFails(updateDoc(doc(db, 'tutors/tutor2'), tutorTerminate('registrar1')));
    await assertFails(updateDoc(doc(db, 'tutors/gone_tutor'), reinstate('registrar1')));
    await assertFails(deleteDoc(doc(db, 'tutors/gone_tutor')));
  });

  it('only the Leading Director terminates an active or suspended tutor, with a reason', async () => {
    await assertSucceeds(updateDoc(doc(as('director1'), 'tutors/tutor1'), tutorTerminate('director1', 'dismissed')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'tutors/tutor2'), tutorTerminate('director1', 'leftAndAbsent', { terminationNote: 'Went home' })));
    await assertFails(updateDoc(doc(as('director1'), 'tutors/tutor3'), { status: 'terminated' }));
    await assertFails(updateDoc(doc(as('director1'), 'tutors/tutor3'), tutorTerminate('director1', 'nope')));
    await assertFails(updateDoc(doc(as('director1'), 'tutors/tutor3'), { ...tutorTerminate('director1'), name: 'Renamed' }));
  });

  it('the Principal, the Deputy and other Directors cannot terminate a tutor', async () => {
    await assertFails(updateDoc(doc(as('principal1'), 'tutors/tutor1'), tutorTerminate('principal1', 'dismissed')));
    await assertFails(updateDoc(doc(as('deputy1'), 'tutors/tutor2'), tutorTerminate('deputy1', 'dismissed')));
    await assertFails(updateDoc(doc(as('director2'), 'tutors/tutor3'), tutorTerminate('director2', 'dismissed')));
  });

  it('a tutor ends only their own account, as a resignation with the stamp', async () => {
    await assertSucceeds(updateDoc(doc(as('tutor1'), 'tutors/tutor1'), tutorSelfEnd('tutor1')));
    await assertFails(updateDoc(doc(as('tutor3'), 'tutors/tutor3'), { status: 'terminated' }));
    await assertFails(updateDoc(doc(as('tutor3'), 'tutors/tutor3'), tutorTerminate('tutor3', 'dismissed')));
    await assertFails(updateDoc(doc(as('tutor3'), 'tutors/tutor1'), tutorSelfEnd('tutor3')));
    await assertFails(updateDoc(doc(as('tutor2'), 'tutors/tutor2'), tutorSelfEnd('tutor2')));
  });

  it('only the Leading Director reinstates a terminated tutor; the tutor cannot do it themselves', async () => {
    await seedTerminated();
    await assertFails(updateDoc(doc(as('gone_tutor'), 'tutors/gone_tutor'), reinstate('gone_tutor')));
    await assertFails(updateDoc(doc(as('principal1'), 'tutors/gone_tutor'), reinstate('principal1')));
    await assertFails(updateDoc(doc(as('director2'), 'tutors/gone_tutor'), reinstate('director2')));
    await assertSucceeds(updateDoc(doc(as('director1'), 'tutors/gone_tutor'), reinstate('director1')));
    await assertFails(updateDoc(doc(as('director1'), 'tutors/tutor1'), reinstate('director1')));
  });

  it('only a terminated tutor can be cleared, and only by the principal or deputy', async () => {
    await seedTerminated();
    await assertFails(deleteDoc(doc(as('principal1'), 'tutors/tutor1')));
    await assertFails(deleteDoc(doc(as('gone_tutor'), 'tutors/gone_tutor')));
    await assertSucceeds(deleteDoc(doc(as('deputy1'), 'tutors/gone_tutor')));
  });

  it('a terminated tutor cannot upload even when an assignment is left over', async () => {
    await seedTerminated();
    const item = { subjectId: 's1', category: 'Notes', fileName: 'n.pdf', fileUrl: 'https://example.com/n.pdf', storagePath: 'subjects/s1/content/n.pdf', isArchived: false, uploadedByTutorId: 'gone_tutor' };
    await assertFails(setDoc(doc(as('gone_tutor'), 'content_items/late1'), item));
  });
});

describe('a leaving tutor\'s assignments', () => {
  it('the principal cannot end a tutor, so cannot remove their assignments that way', async () => {
    const db = as('principal1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'tutors/tutor1'), tutorTerminate('principal1'));
    batch.delete(doc(db, 'tutor_assignments/tutor1_s1'));
    await assertFails(batch.commit());
  });

  it('the Leading Director clears the old assignments as a terminated tutor is reinstated', async () => {
    await seedTerminated();
    const db = as('director1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'tutors/gone_tutor'), reinstate('director1'));
    batch.delete(doc(db, 'tutor_assignments/gone_tutor_s1'));
    await assertSucceeds(batch.commit());
    await assertFails(deleteDoc(doc(as('director1'), 'tutor_assignments/tutor2_s1')));
  });

  it('the principal cannot remove the assignments of a tutor who stays', async () => {
    await assertFails(deleteDoc(doc(as('principal1'), 'tutor_assignments/tutor1_s1')));
    await assertFails(deleteDoc(doc(as('deputy1'), 'tutor_assignments/tutor2_s1')));
  });

  it('the principal clears leftover assignments of a tutor who already left', async () => {
    await seedTerminated();
    await assertSucceeds(deleteDoc(doc(as('principal1'), 'tutor_assignments/gone_tutor_s1')));
  });

  it('the registrar and an assistant can remove any assignment; others cannot', async () => {
    await assertSucceeds(deleteDoc(doc(as('registrar1'), 'tutor_assignments/tutor1_s1')));
    await assertFails(deleteDoc(doc(as('bursar1'), 'tutor_assignments/tutor2_s1')));
    await assertSucceeds(deleteDoc(doc(as('regasst1'), 'tutor_assignments/tutor2_s1')));
  });
});
