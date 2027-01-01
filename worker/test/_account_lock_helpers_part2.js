import assert from 'node:assert/strict';
import { deviceCode, recordKind, resetDevice } from '../src/account_kind.js';
import { admissionKey } from '../src/student_account.js';
import { keyedHash } from '../src/device_common.js';
import { KEY, NEXT, NUMBER } from './_account_lock_helpers.js';

export const link = (w) => {
  w.store.set('student_links/uid-1', { studentId: 's1', admissionNumber: NUMBER, admissionKey: KEY });
  w.store.set(`student_link_owners/${KEY}`, { uid: 'uid-1' });
};

export const reenter = (w) => {
  w.store.set('students/s1', { ...w.store.get('students/s1'), movedTo: NEXT, movedToId: 's2' });
  w.store.set('students/s2', { name: 'Mary Anne Banda', admissionNumber: NEXT });
};
