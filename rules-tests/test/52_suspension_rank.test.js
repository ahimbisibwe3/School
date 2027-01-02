'use strict';
const { assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, updateDoc } = require('firebase/firestore');

const { as, statusChange } = require('./_helpers');

describe('a suspension is lifted only by its own rank or higher', () => {
  const change = (who, target, status, extra = {}) =>
    updateDoc(doc(as(who), `staff/${target}`), { ...statusChange(who, status), ...extra });

  it('the principal cannot lift the Leading Director\u2019s suspension', async () => {
    await assertSucceeds(change('director1', 'askari1', 'suspended'));
    await assertFails(change('principal1', 'askari1', 'active'));
    await assertFails(change('principal1', 'askari1', 'suspended', { suspendedRank: 2 }));
    await assertSucceeds(change('director1', 'askari1', 'active'));
  });

  it('a higher rank can lift a lower one', async () => {
    await assertSucceeds(change('principal1', 'askari1', 'suspended'));
    await assertSucceeds(change('director1', 'askari1', 'active'));
  });

  it('a suspension cannot claim a lower or missing rank', async () => {
    await assertFails(change('director1', 'askari1', 'suspended', { suspendedRank: 1 }));
    await assertFails(updateDoc(doc(as('principal1'), 'staff/askari1'), {
      ...statusChange('principal1', 'active'), status: 'suspended',
    }));
  });
});
