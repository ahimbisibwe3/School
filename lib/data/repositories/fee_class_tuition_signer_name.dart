part of 'fee_repository.dart';

extension FeeClassTuitionSignerName on FeeRepository {
  /// The signed-in staff member's name for a history entry, kept with it
  /// because the other office cannot read this person's staff record.
  Future<String> _signerName() async {
    try {
      final data =
          (await _firestore.collection('staff').doc(_uid).get()).data();
      final name = data?['name'];
      return name is String && name.trim().isNotEmpty
          ? name.trim().length > 100
              ? name.trim().substring(0, 100)
              : name.trim()
          : 'Staff';
    } on FirebaseException {
      return 'Staff';
    }
  }

  /// What each save of a class's setup changed, newest first.
  Future<List<ClassTuitionChange>> classSetupHistory(
    ProgramType programType,
    int year,
    int semester,
  ) async {
    try {
      final snap = await _classTuition(programType, year, semester)
          .collection('changes')
          .orderBy('changedAt', descending: true)
          .limit(100)
          .get();
      return [for (final d in snap.docs) ClassTuitionChange.fromMap(d.data())];
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the change history. Check your connection and try '
        'again.',
      );
    }
  }
}
