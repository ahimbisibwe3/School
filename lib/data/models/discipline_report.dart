import 'package:cloud_firestore/cloud_firestore.dart';

import 'discipline_case.dart';

enum ReportState {
  pending('Waiting for the Registrar'),
  verified('Verified'),
  ignored('Not taken up');

  final String label;
  const ReportState(this.label);
}

/// A case someone logged, awaiting or holding the Registrar's decision.
class DisciplineReport {
  final String id;
  final String admissionNumber;
  final String studentName;

  /// YYYY-MM-DD.
  final String date;
  final String offence;
  final String action;
  final String reportedBy;
  final String reportedByName;
  final DateTime createdAt;
  final ReportState state;

  /// The Registrar's message to the reporter; empty while pending.
  final String outcome;

  const DisciplineReport({
    required this.id,
    required this.admissionNumber,
    required this.studentName,
    required this.date,
    required this.offence,
    required this.reportedBy,
    required this.reportedByName,
    required this.createdAt,
    this.action = '',
    this.state = ReportState.pending,
    this.outcome = '',
  });

  /// Longest message the rules (and a notice) accept.
  static const int maxOutcome = 1000;

  factory DisciplineReport.fromMap(String id, Map<String, dynamic> data) =>
      DisciplineReport(
        id: id,
        admissionNumber: data['admissionNumber'] as String? ?? '',
        studentName: data['studentName'] as String? ?? '',
        date: data['date'] as String? ?? '',
        offence: data['offence'] as String? ?? '',
        action: data['action'] as String? ?? '',
        reportedBy: data['reportedBy'] as String? ?? '',
        reportedByName: data['reportedByName'] as String? ?? '',
        // A report just written here has no server time yet.
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        state: ReportState.values.asNameMap()[data['state']] ??
            ReportState.pending,
        outcome: data['outcome'] as String? ?? '',
      );

  /// The live case a verified report becomes; the student can see it.
  DisciplineCase toCase() => DisciplineCase(
        id: id,
        admissionNumber: admissionNumber,
        date: date,
        offence: offence,
        action: action,
        visible: true,
      );

  /// Newest first.
  static List<DisciplineReport> sorted(Iterable<DisciplineReport> reports) =>
      [...reports]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}
