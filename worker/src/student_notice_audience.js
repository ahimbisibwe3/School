// Who a student notice is for. An audience key is also the FCM topic (with a
// school_ prefix); the app follows the same ones (student_topics.dart).
//   all  p_{programme}  y_{year}  p_{programme}_y_{year}   (the Principal)
//   p_{programme}_set_{set}   one set of a programme        (custom staff)
//   s_{studentId}             one student                   (custom staff)

export const PROGRAMMES = [
  'certificateMidwifery', 'certificateNursing', 'diplomaDirectMidwifery',
  'diplomaDirectNursing', 'diplomaExtensionMidwifery', 'diplomaExtensionNursing',
];
export const YEARS = [1, 2, 3];

const STUDENT_ID = /^[A-Za-z0-9_-]{1,128}$/;

// A set is a number, x.5 after a pushback (15.5). A topic name may not hold
// a space, so the point becomes a dash.
export const setKey = (n) => String(n).replace('.', '-');

export function validSet(n) {
  return typeof n === 'number' && Number.isFinite(n) && n > 0 && n < 1000 &&
    (n * 2) % 1 === 0;
}

// The key for what a custom staff member chose, or null when it is not valid.
export function scopeAudience(scope) {
  if (scope?.kind === 'class' && PROGRAMMES.includes(scope.programme) &&
      YEARS.includes(scope.year)) {
    return `p_${scope.programme}_y_${scope.year}`;
  }
  if (scope?.kind === 'set' && PROGRAMMES.includes(scope.programme) &&
      validSet(scope.setNumber)) {
    return `p_${scope.programme}_set_${setKey(scope.setNumber)}`;
  }
  if (scope?.kind === 'student' && STUDENT_ID.test(scope.studentId ?? '')) {
    return `s_${scope.studentId}`;
  }
  return null;
}

// Every key a student belongs to.
export function studentAudiences(student, studentId) {
  const p = student.programType;
  const keys = ['all', `p_${p}`, `y_${Number(student.year)}`,
    `p_${p}_y_${Number(student.year)}`, `s_${studentId}`];
  if (student.setNumber != null && validSet(Number(student.setNumber))) {
    keys.push(`p_${p}_set_${setKey(Number(student.setNumber))}`);
  }
  return new Set(keys);
}
