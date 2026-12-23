part of 'coursework_repository.dart';

extension CourseworkRepositorySetResult on CourseworkRepository {
  /// Replaces or removes one unit; others untouched.
  void _setResult(
    WriteBatch batch,
    CourseworkEntry entry,
    String uid,
    Object value,
  ) {
    batch.set(
      _results(entry.admissionNumber),
      {
        'admissionNumber': entry.admissionNumber,
        'subjects': {entry.subjectId: value},
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(
        mergeFields: [
          'admissionNumber',
          FieldPath(['subjects', entry.subjectId]),
          'updatedBy',
          'updatedAt',
        ],
      ),
    );
  }
}
