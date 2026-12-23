'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { plan, numberKey } = require('./backfill_admission_numbers');

test('key matches the rules and the app', () => {
  assert.strictEqual(numberKey('ADM-JULY26-CN-001'), 'N_ADM-JULY26-CN-001');
  assert.strictEqual(numberKey('N2026/0012'), 'N2026_0012');
});

test('creates what is missing and leaves what is right', () => {
  const r = plan(
    [{ id: 'a', admissionNumber: 'X1' }, { id: 'b', admissionNumber: 'X2' }],
    new Map([['N_X1', 'a']]),
  );
  assert.deepStrictEqual(r.create, [{ key: 'N_X2', admissionNumber: 'X2', studentId: 'b' }]);
  assert.deepStrictEqual(r.present, ['N_X1']);
});

test('duplicates, conflicts and missing numbers are reported, never written', () => {
  const r = plan(
    [{ id: 'a', admissionNumber: 'D' }, { id: 'b', admissionNumber: 'D' },
     { id: 'c', admissionNumber: 'C' }, { id: 'd' }, { id: 'e', admissionNumber: '  ' }],
    new Map([['N_C', 'zzz']]),
  );
  assert.deepStrictEqual(r.create, []);
  assert.deepStrictEqual(r.duplicates, [{ key: 'N_D', ids: ['a', 'b'] }]);
  assert.deepStrictEqual(r.conflicts, [{ key: 'N_C', indexed: 'zzz', record: 'c' }]);
  assert.deepStrictEqual(r.noNumber, ['d', 'e']);
});
