part of 'fee_repository.dart';

extension FeeClassTuition on FeeRepository {
  DocumentReference<Map<String, dynamic>> _classTuition(
    ProgramType programType,
    int year,
    int semester,
  ) =>
      _firestore
          .collection('class_tuition')
          .doc('${programType.name}_Y${year}S$semester');

  /// The tuition saved for a class, or null if none has been.
  Future<int?> savedClassTuition(
    ProgramType programType,
    int year,
    int semester,
  ) async {
    try {
      final saved = await _classTuition(programType, year, semester).get();
      return saved.data()?['tuition'] as int?;
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the saved tuition. Check your connection and try '
        'again.',
      );
    }
  }

  /// Everything saved for a class (lines, requirements, auto-confirm), or
  /// null if nothing has been.
  Future<ClassSetup?> savedClassSetup(
    ProgramType programType,
    int year,
    int semester,
  ) async {
    try {
      final data =
          (await _classTuition(programType, year, semester).get()).data();
      if (data == null || data['tuition'] is! int) return null;
      return ClassSetup.fromMap(data);
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the saved class details. Check your connection and '
        'try again.',
      );
    }
  }
}
