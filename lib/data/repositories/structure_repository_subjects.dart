part of 'structure_repository.dart';

extension StructureRepositorySubjects on StructureRepository {
  CollectionReference<Map<String, dynamic>> get _subjects =>
      _firestore.collection('subjects');

  /// Throws first if year/semester is invalid.
  Future<Subject> createSubject({
    required String name,
    required ProgramType programType,
    required int year,
    required int semester,
  }) async {
    await ConnectivityGuard.requireOnline();
    final draft = Subject(
      id: '', // assigned by Firestore on write
      name: name,
      programType: programType,
      year: year,
      semester: semester,
      createdAt: DateTime.now(),
    );

    if (!draft.hasValidYearSemester) {
      final track = kTrackDefinitions[programType];
      final validSemesters = track?.semestersPerYear[year];
      throw UnknownFailure(
        'Year $year, Semester $semester is not valid for '
        '${track?.label ?? programType.name}. '
        '${validSemesters != null ? "Year $year has $validSemesters semester(s)." : "There is no Year $year."}',
      );
    }

    await const VerificationGate().hold(
      PendingType.subjectCreate,
      target: programType.name,
      summary: 'Add the subject "$name"',
      payload: () => {
        'name': name,
        'programType': programType.name,
        'year': year,
        'semester': semester,
      },
    );
    final docRef = await _subjects.add(draft.toFirestore());
    final snapshot = await docRef.get();
    return Subject.fromFirestore(snapshot);
  }

  /// Subjects of one track, live.
  Stream<List<Subject>> watchSubjectsForTrack(ProgramType programType) {
    return _subjects
        .where('programType', isEqualTo: programType.name)
        .orderBy('year')
        .orderBy('semester')
        .snapshots()
        .map((snap) => snap.docs.map(Subject.fromFirestore).toList());
  }

  /// Subjects of one track for a year and semester; 0 means any. Filtered
  /// here so no extra index is needed. Sorted by name.
  Future<List<Subject>> subjectsFor(
    ProgramType programType, {
    int year = 0,
    int semester = 0,
  }) async {
    final snap =
        await _subjects.where('programType', isEqualTo: programType.name).get();
    final list = snap.docs
        .map(Subject.fromFirestore)
        .where((s) =>
            (year == 0 || s.year == year) &&
            (semester == 0 || s.semester == semester))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  /// All subjects; prefer the per-track query.
  Stream<List<Subject>> watchAllSubjects() {
    return _subjects.snapshots().map(
          (snap) => snap.docs.map(Subject.fromFirestore).toList(),
        );
  }
}
