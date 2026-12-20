import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { applicationFrom, phone } from '../src/admissions_form.js';
import {
  form,
  fails,
} from './_admissions_helpers.js';

describe('Admission form checks', () => {
  it('normalises phone numbers and rejects wrong lengths', () => {
    assert.equal(phone('0700 000001'), '+256700000001');
    for (const wrong of ['07553268552', '+2567000000', '12345']) {
      assert.throws(() => phone(wrong), fails(400));
    }
  });

  it('rejects impossible dates and ages, missing grades and no consent', () => {
    const today = new Date().toISOString().slice(0, 10);
    for (const changes of [
      { dateOfBirth: today }, { dateOfBirth: '2005-02-30' }, { grades: [] },
      { consent: false }, { programmes: [] }, { fullName: 'One' },
    ]) {
      assert.throws(() => applicationFrom(form(changes)), fails(400));
    }
  });
});
