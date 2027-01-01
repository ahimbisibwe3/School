'use strict';

const { doc, setDoc, serverTimestamp } = require('firebase/firestore');
const { env } = require('./_helpers');

const ID = '20270105-1432-class-diplomaExtensionNursing-Y1S2';
const KEY = 'diplomaExtensionNursing_Y1S2';
const parentPath = `circulars/${ID}`;
const classPath = `circulars/${ID}/classes/${KEY}`;
const datesPath = `circulars/${ID}/dates/${KEY}`;

const stamp = (uid) => ({ updatedBy: uid, updatedAt: serverTimestamp() });

const payment = {
  schoolPay: true,
  noCash: true,
  bankName: 'Test Bank',
  accountName: 'Test School',
  accountNumber: '0000000000',
};

const parent = (uid, extra = {}) => ({
  semester: ID,
  title: 'January 2027',
  scope: 'class',
  target: 'diplomaExtensionNursing_Y1S2',
  status: 'draft',
  intro: 'Dear parents, guardians and students',
  closing: 'Thank you',
  payment,
  ...stamp(uid),
  ...extra,
});

const classBlock = (uid, extra = {}) => ({
  programType: 'diplomaExtensionNursing',
  year: 1,
  semester: 2,
  label: 'DNE/DME (1:2)',
  lines: [
    { name: 'Tuition', amount: 1000000 },
    { name: 'Clinicals', amount: 280000 },
  ],
  total: 1280000,
  plan: {
    startMinimum: 1250000,
    instalments: [{ amount: 500000, due: '2027-03-01' }],
    clearBy: 'before examinations',
  },
  requirements: [{ id: 'r1', name: 'Surgical gloves', quantity: '2 boxes' }],
  ...stamp(uid),
  ...extra,
});

const dates = (uid, extra = {}) => ({
  reportingDate: '2027-01-15',
  reportingTime: '17:00',
  note: 'two weeks at the psychiatric hospital',
  ...stamp(uid),
  ...extra,
});

// Turns a senior's Auto-verify switch off, so their assistant must be approved.
async function autoVerifyOff(senior) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'settings/autoVerify'), { [senior]: false });
  });
}

// Seeds a circular with the rules off, as `draft` or `published`.
async function seed(status = 'draft') {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const extra = status === 'published' ? { publishedAt: new Date() } : {};
    await setDoc(doc(db, parentPath), {
      ...parent('bursar1', extra), status, updatedAt: new Date(),
    });
    await setDoc(doc(db, classPath), { ...classBlock('bursar1'), updatedAt: new Date() });
  });
}

module.exports = {
  ID, KEY, parentPath, classPath, datesPath,
  stamp, parent, classBlock, dates, seed, autoVerifyOff,
};
