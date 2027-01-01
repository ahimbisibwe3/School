part of 'coursework_sheet_repository.dart';

extension CourseworkSheetSync on CourseworkSheetRepository {
  /// Registrar side: makes the sheets match the students and the settings.
  /// Writes only the sheets that changed. Returns how many it wrote.
  Future<int> syncSheets({
    required List<StudentRecord> students,
    required List<Subject> subjects,
    required CourseworkSettings settings,
    required Set<String> subjectsWithTutor,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 0;
    final wanted = CourseworkSheetRepository.sheetsFor(
      students: students,
      subjects: [
        for (final s in subjects)
          if (subjectsWithTutor.contains(s.id)) s,
      ],
      settings: settings,
    );
    final existing = {
      for (final d in (await _sheets.get()).docs)
        d.id: CourseworkSheet.fromFirestore(d),
    };
    var written = 0;
    var batch = _firestore.batch();
    var inBatch = 0;
    for (final sheet in wanted) {
      final old = existing[sheet.id];
      if (old != null && old.sameContentAs(sheet)) continue;
      batch.set(_sheets.doc(sheet.id), {
        ...sheet.toMap(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      written++;
      if (++inBatch == 400) {
        await batch.commit();
        batch = _firestore.batch();
        inBatch = 0;
      }
    }
    if (inBatch > 0) await batch.commit();
    return written;
  }

  /// Marks the tutor's submission as taken into Coursework. When the
  /// Registrar changed any mark ([final] differs from what the tutor sent),
  /// the tutor's record keeps the corrected marks and an edit is logged with
  /// the before, the after and [reason].
  Future<void> take(
    TutorMark mark,
    Map<String, double> finalMarks,
    String? reason,
  ) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ref = _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber));
    final changed = !_same(mark.marks, finalMarks);
    final batch = _firestore.batch();
    batch.set(ref, {
      ...TutorMark(
        admissionNumber: mark.admissionNumber,
        subjectId: mark.subjectId,
        sheet: mark.sheet,
        marks: finalMarks,
        status: MarkStatus.accepted,
        tutorId: mark.tutorId,
      ).toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (changed) {
      batch.set(ref.collection('edits').doc(), {
        'before': mark.marks,
        'after': finalMarks,
        'reason': (reason ?? '').trim(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
