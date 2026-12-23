// Their questions stay theirs under the new number. One batch is moved per
// call, to stay within the Worker's request budget; true when none are left
// under `from`.
const QUESTION_BATCH = 40;

async function moveQuestions(env, tools, from, to) {
  const rows = await tools.query(env, '', {
    from: [{ collectionId: 'student_questions' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'admissionKey' }, op: 'EQUAL', value: { stringValue: from },
      },
    },
    limit: QUESTION_BATCH,
  });
  for (const { id, ...question } of rows) {
    await tools.writeDocument(env, `student_questions/${id}`, {
      ...question,
      admissionKey: to,
      // The query returns times as text.
      ...Object.fromEntries(['createdAt', 'answeredAt', 'removedAt']
        .filter((f) => question[f])
        .map((f) => [f, new Date(question[f])])),
    });
  }
  return rows.length < QUESTION_BATCH;
}

// Moves one batch of questions from the first key that still has any. Returns
// the keys that still hold questions, in order (empty when all are moved).
export async function moveSome(env, tools, sources, to) {
  for (let i = 0; i < sources.length; i++) {
    if (!(await moveQuestions(env, tools, sources[i], to))) return sources.slice(i);
  }
  return [];
}
