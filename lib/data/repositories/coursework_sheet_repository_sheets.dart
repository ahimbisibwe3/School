part of 'coursework_sheet_repository.dart';

extension CourseworkSheetRepositorySheets on CourseworkSheetRepository {
  CollectionReference<Map<String, dynamic>> get _sheets =>
      _firestore.collection('coursework_sheets');

  CollectionReference<Map<String, dynamic>> get _marks =>
      _firestore.collection('tutor_marks');

  /// Tutor side: the sheets of the subjects this tutor teaches.
  Future<List<CourseworkSheet>> sheetsForSubjects(
      Iterable<String> subjectIds) async {
    final result = <CourseworkSheet>[];
    for (final id in subjectIds) {
      final snap = await _sheets.where('subjectId', isEqualTo: id).get();
      result.addAll(snap.docs.map(CourseworkSheet.fromFirestore));
    }
    result.sort((a, b) => a.title.compareTo(b.title));
    return result;
  }

  /// The marks entered so far on a sheet, by admission number.
  Stream<Map<String, TutorMark>> watchMarks(CourseworkSheet sheet) => _marks
      .where('subjectId', isEqualTo: sheet.subjectId)
      .where('sheet', isEqualTo: sheet.id)
      .snapshots()
      .map((snap) => {
            for (final d in snap.docs)
              d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
          });

  /// Saves the tutor's marks. [submit] hands them to the Registrar; until
  /// then they stay a draft the tutor can change. A student with nothing
  /// entered is skipped.
  Future<void> saveMarks(
    CourseworkSheet sheet,
    Map<String, Map<String, double>> marksByStudent, {
    required bool submit,
    Map<String, TutorMark> existing = const {},
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final batch = _firestore.batch();
    marksByStudent.forEach((admission, marks) {
      if (marks.isEmpty) return;
      batch.set(
        _marks.doc(CourseworkSheet.markId(sheet.subjectId, admission)),
        {
          ...TutorMark(
            admissionNumber: admission,
            subjectId: sheet.subjectId,
            sheet: sheet.id,
            marks: marks,
            status: submit ? MarkStatus.submitted : MarkStatus.draft,
            note: existing[admission]?.note ?? '',
            tutorId: uid,
          ).toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    });
    await batch.commit();
  }

  /// Registrar side: everything the tutors entered for one subject, by
  /// admission number.
  Future<Map<String, TutorMark>> marksForSubject(String subjectId) async {
    final snap = await _marks.where('subjectId', isEqualTo: subjectId).get();
    return {
      for (final d in snap.docs)
        d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
    };
  }
}
