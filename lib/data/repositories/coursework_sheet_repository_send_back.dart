part of 'coursework_sheet_repository.dart';

extension CourseworkSheetRepositorySendBack on CourseworkSheetRepository {
  /// The Registrar sends a tutor's marks back with a note; the tutor can then
  /// change and send them again.
  Future<void> sendBack(TutorMark mark, String note) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber))
        .set({
      ...TutorMark(
        admissionNumber: mark.admissionNumber,
        subjectId: mark.subjectId,
        sheet: mark.sheet,
        marks: mark.marks,
        status: MarkStatus.returned,
        note: note.trim(),
        tutorId: mark.tutorId,
      ).toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Every sheet, for the Registrar's overview.
  Future<List<CourseworkSheet>> allSheets() async {
    final snap = await _sheets.get();
    return snap.docs.map(CourseworkSheet.fromFirestore).toList();
  }

  /// Every mark a tutor has saved, grouped by sheet then admission number.
  Future<Map<String, Map<String, TutorMark>>> allMarksBySheet() async {
    final snap = await _marks.get();
    final out = <String, Map<String, TutorMark>>{};
    for (final d in snap.docs) {
      final mark = TutorMark.fromMap(d.data());
      (out[mark.sheet] ??= {})[mark.admissionNumber] = mark;
    }
    return out;
  }

  /// One sheet's marks, read once (the tutor's class list).
  Future<Map<String, TutorMark>> marksOnce(CourseworkSheet sheet) async {
    final snap = await _marks
        .where('subjectId', isEqualTo: sheet.subjectId)
        .where('sheet', isEqualTo: sheet.id)
        .get();
    return {
      for (final d in snap.docs)
        d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
    };
  }
}
