part of 'coursework_repository.dart';

extension CourseworkRepositoryFirestore on CourseworkRepository {
  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _coursework =>
      _firestore.collection('coursework');

  DocumentReference<Map<String, dynamic>> _results(String admissionNumber) => _firestore
      .collection('student_results')
      .doc(AdmissionNumber.bioKey(admissionNumber));

  Future<List<CourseworkEntry>> _fetch(
    String field,
    String value,
  ) async {
    try {
      final found = await _coursework.where(field, isEqualTo: value).get();
      return [for (final d in found.docs) CourseworkEntry.fromMap(d.data())];
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not load the coursework. Check your connection and try again.',
      );
    }
  }

  Future<List<CourseworkEntry>> forSubject(String subjectId) =>
      _fetch('subjectId', subjectId);

  /// Saves without changing what students see.
  Future<void> saveDrafts(List<CourseworkEntry> entries) => _write(
        PendingType.courseworkDrafts,
        entries,
        (batch, entry, uid) => _setDraft(batch, entry, uid),
        requireOnline: false,
      );

  /// Saves and shows the marks to each student. Every entry must be complete.
  Future<void> publish(List<CourseworkEntry> entries) {
    assert(entries.every((e) => e.marks.isComplete));
    return _write(PendingType.courseworkPublish, entries,
        (batch, entry, uid) {
      _setDraft(
        batch,
        entry.copyWith(published: true, pendingChanges: false),
        uid,
      );
      _setResult(batch, entry, uid, {
        'subjectName': entry.subjectName,
        'programType': entry.programType,
        'year': entry.year,
        'semester': entry.semester,
        'marks': entry.marks.values,
        'components': [for (final c in entry.marks.parts) c.toMap()],
        'passPercent': entry.marks.passPercent,
        'percent': entry.marks.percent,
        if (entry.grade != null) 'grade': entry.grade!,
      });
    });
  }

  /// Hides published results from the students again. The marks are kept.
  Future<void> recall(List<CourseworkEntry> entries) =>
      _write(PendingType.courseworkRecall, entries, (batch, entry, uid) {
        _setDraft(
          batch,
          entry.copyWith(published: false, pendingChanges: false),
          uid,
        );
        _setResult(batch, entry, uid, FieldValue.delete());
      });

  void _setDraft(WriteBatch batch, CourseworkEntry entry, String uid) {
    batch.set(
      _coursework
          .doc('${entry.subjectId}_${AdmissionNumber.bioKey(entry.admissionNumber)}'),
      {
        'admissionNumber': entry.admissionNumber,
        'subjectId': entry.subjectId,
        'subjectName': entry.subjectName,
        'programType': entry.programType,
        'year': entry.year,
        'semester': entry.semester,
        'marks': entry.marks.values,
        'published': entry.published,
        'pendingChanges': entry.pendingChanges,
        'components': [for (final c in entry.marks.parts) c.toMap()],
        'passPercent': entry.marks.passPercent,
        'percent': entry.marks.percent,
        if (entry.grade != null) 'grade': entry.grade,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }
}
