// Fee lookup limits, matching and keys.


// Fee lookups per student per day, counting every lookup. Students and
// parents share the one quota. The day follows Kampala time (GMT+3).
export const DAILY_LOOKUPS = 5;
export const ANSWER_FIELDS = [
  'dateOfBirth', 'address', 'studentName', 'primarySchool', 'secondarySchool',
];

// Capitals, punctuation, extra spaces and word order do not matter.
const words = (text) =>
  String(text ?? '').toLowerCase().normalize('NFKD').replace(/\p{M}/gu, '')
    .split(/[^\p{L}\p{N}]+/u).filter(Boolean).sort().join(' ');

export const same = (given, stored) => words(stored) !== '' && words(given) === words(stored);

// The Kampala calendar day (GMT+3, no daylight saving) as YYYY-MM-DD.
export const kampalaDay = (now = Date.now()) =>
  new Date(now + 3 * 60 * 60 * 1000).toISOString().slice(0, 10);

// Same id as AdmissionNumber.bioKey in the app.
export const bioKey = (number) =>
  number.includes('/') ? number.replaceAll('/', '_') : `N_${number}`;
