part of 'coursework_sheet_repository.dart';

/// One logged correction.
class MarkEdit {
  final Map<String, double> before;
  final Map<String, double> after;
  final String reason;
  final DateTime? at;
  final String by;
  const MarkEdit({
    required this.before,
    required this.after,
    required this.reason,
    required this.at,
    required this.by,
  });
}

extension CourseworkSheetEdits on CourseworkSheetRepository {
  /// The corrections the Registrar made to one student's marks, newest first.
  Future<List<MarkEdit>> editsFor(TutorMark mark) async {
    final snap = await _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber))
        .collection('edits')
        .get();
    final edits = [
      for (final d in snap.docs)
        MarkEdit(
          before: _doubles(d.data()['before']),
          after: _doubles(d.data()['after']),
          reason: d.data()['reason'] as String? ?? '',
          at: (d.data()['updatedAt'] as Timestamp?)?.toDate(),
          by: d.data()['updatedBy'] as String? ?? '',
        ),
    ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
    return edits;
  }
}
