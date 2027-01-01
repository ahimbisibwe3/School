import 'carried_balance.dart';
import 'circular_issue_parts.dart';

/// What this student still owes from before, as the Worker returns it.
class CircularBalanceView {
  final bool tuitionClear;
  final int tuitionBehind;
  final bool requirementsClear;
  final List<BalanceItem> requirementsBehind;

  const CircularBalanceView({
    required this.tuitionClear,
    required this.tuitionBehind,
    required this.requirementsClear,
    required this.requirementsBehind,
  });

  bool get isClear => tuitionClear && requirementsClear;

  factory CircularBalanceView.fromJson(Map<String, dynamic> json) =>
      CircularBalanceView(
        tuitionClear: json['tuitionClear'] == true,
        tuitionBehind: (json['tuitionBehind'] as num?)?.toInt() ?? 0,
        requirementsClear: json['requirementsClear'] == true,
        requirementsBehind: [
          for (final i in json['requirementsBehind'] as List? ?? const [])
            BalanceItem.fromMap(Map<String, dynamic>.from(i as Map)),
        ],
      );
}

/// Where and when the class reports. `YYYY-MM-DD` and `HH:mm`.
class CircularReporting {
  final String date;
  final String time;
  final String note;

  /// Who signs the circular (the Registrar); empty if not recorded.
  final String signedName;
  final String signedPosition;

  const CircularReporting({
    required this.date,
    required this.time,
    this.note = '',
    this.signedName = '',
    this.signedPosition = '',
  });

  factory CircularReporting.fromJson(Map<String, dynamic> json) =>
      CircularReporting(
        date: json['reportingDate'] as String? ?? '',
        time: json['reportingTime'] as String? ?? '',
        note: json['note'] as String? ?? '',
        signedName: json['signedName'] as String? ?? '',
        signedPosition: json['signedPosition'] as String? ?? '',
      );
}

/// How the student's circular was given: a built copy or an uploaded file,
/// and when and why it was corrected. Never what it said before.
class CircularIssuedInfo {
  final bool isFile;
  final String? issuedAt;
  final List<({String at, String reason})> corrections;
  final IssuedFile? file;

  const CircularIssuedInfo({
    this.isFile = false,
    this.issuedAt,
    this.corrections = const [],
    this.file,
  });

  factory CircularIssuedInfo.fromJson(Map<String, dynamic> json) =>
      CircularIssuedInfo(
        isFile: json['kind'] == 'file',
        issuedAt: json['issuedAt'] as String?,
        corrections: [
          for (final c in json['corrections'] as List? ?? const [])
            (
              at: (c as Map)['at'] as String? ?? '',
              reason: c['reason'] as String? ?? '',
            ),
        ],
        file: json['file'] == null
            ? null
            : IssuedFile.fromMap(Map<String, dynamic>.from(json['file'] as Map)),
      );
}
