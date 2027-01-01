part of 'uhpab_attempt_repository.dart';

extension UhpabAttemptCorrections on UhpabAttemptRepository {
  /// Corrects the mark of a sat entry. With [latest] (the paper's most recent
  /// sitting) the mark in `uhpab_results` is corrected too. A [published]
  /// entry (or one already [flagged]) is flagged `corrected`, which the rules
  /// require, and its mark stays visible to the student.
  Future<void> correctSitting({
    required String personId,
    required String admissionNumber,
    required UhpabAttempt corrected,
    required bool latest,
    bool published = false,
    bool flagged = false,
  }) async {
    await UhpabAttemptRepository._gate.hold(
      PendingType.uhpabSittingCorrect,
      target: 'uhpab_attempts',
      summary: '${PendingType.uhpabSittingCorrect.label}: '
          '${corrected.subjectName} for $admissionNumber '
          '(attempt ${corrected.attempt}, now ${corrected.summary})'
          '${published ? ', already published' : ''}',
      payload: () => {
        'personId': personId,
        'admissionNumber': admissionNumber,
        'attempt': corrected.toMap(),
        'latest': latest,
        'published': published,
        'flagged': flagged,
      },
    );
    await _write((uid) {
      final batch = _firestore.batch();
      batch.update(_sittings(personId).doc(corrected.id), {
        'outcome': corrected.outcome.name,
        'mark': corrected.mark,
        if (published || flagged) 'corrected': true,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final draft = latest
          ? _draftMark(admissionNumber, corrected, uid, published: published)
          : null;
      if (draft != null) batch.set(draft.ref, draft.data, draft.options);
      return batch.commit();
    });
  }

  /// The write that sets the paper's mark in `uhpab_results` (as a draft
  /// unless [published]) and leaves the student's other marks alone; null for
  /// a missed paper, which has no mark.
  ({
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, Object> data,
    SetOptions options,
  })? _draftMark(
    String admissionNumber,
    UhpabAttempt attempt,
    String uid, {
    bool published = false,
  }) {
    final mark = attempt.mark;
    if (mark == null) return null;
    final unit = UhpabUnit(
      subjectId: attempt.subjectId,
      subjectName: attempt.subjectName,
      year: attempt.year,
      semester: attempt.semester,
      mark: mark,
      published: published,
    );
    return (
      ref: _results(admissionNumber),
      data: {
        'admissionNumber': admissionNumber,
        'units': {attempt.subjectId: unit.toMap()},
        // A new draft takes the subject off the published list, so the
        // student sees nothing for it until Publish results. A correction of
        // a published sitting leaves the list alone and stays visible.
        if (!published)
          'publishedUnits': FieldValue.arrayRemove([attempt.subjectId]),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      options: SetOptions(
        mergeFields: [
          'admissionNumber',
          FieldPath(['units', attempt.subjectId]),
          if (!published) 'publishedUnits',
          'updatedBy',
          'updatedAt',
        ],
      ),
    );
  }
}
