// Part of admissions_letter.js: split out so each file stays short. admissions_letter.js re-exports it.
import { HttpError } from './common.js';
import { holds, json, staffCaller } from './admissions_common.js';
import { classSetup } from './admissions_letter_setup.js';

export async function lettersToConfirm(request, env, tools) {
  await staffCaller(request, env, tools,
    (s) => s.role === 'bursar' || holds(s, 'bursarAssistant'),
    'Only the Bursar’s office can see letters to confirm.');
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'admission_applications' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'submitted' },
      },
    },
    limit: 500,
  });
  const letters = [];
  for (const row of rows) {
    if (row.letter?.status !== 'awaiting_review' || row.admittedNumber) continue;
    let setup = null;
    try {
      setup = await classSetup(env, tools, row.letter.track);
    } catch (error) {
      if (!(error instanceof HttpError)) throw error;
    }
    letters.push({
      id: row.id,
      reference: row.reference,
      fullName: row.fullName,
      intake: row.intake,
      letter: {
        track: row.letter.track,
        semester: row.letter.semester,
        className: row.letter.className,
        startDate: row.letter.startDate,
        subjects: row.letter.subjects,
        schoolInfo: row.letter.schoolInfo,
        submittedAt: row.letter.submittedAt,
      },
      setup,
    });
  }
  return json({ letters });
}
