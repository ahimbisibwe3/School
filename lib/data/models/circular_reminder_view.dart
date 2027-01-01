import 'circular_reminder.dart';

/// A reminder as the Worker returns it to the student it is for.
class ReminderView {
  final int seq;
  final String? sentAt;
  final int tuitionOwed;
  final int tuitionBehind;
  final String note;
  final List<PendingItem> missing;
  final List<PendingItem> behind;

  const ReminderView({
    required this.seq,
    this.sentAt,
    this.tuitionOwed = 0,
    this.tuitionBehind = 0,
    this.note = '',
    this.missing = const [],
    this.behind = const [],
  });

  factory ReminderView.fromJson(Map<String, dynamic> json) {
    List<PendingItem> items(Object? v) => [
          for (final i in v as List? ?? const [])
            PendingItem.fromMap(Map<String, dynamic>.from(i as Map)),
        ];
    return ReminderView(
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      sentAt: json['sentAt'] as String?,
      tuitionOwed: (json['tuitionOwed'] as num?)?.toInt() ?? 0,
      tuitionBehind: (json['tuitionBehind'] as num?)?.toInt() ?? 0,
      note: json['note'] as String? ?? '',
      missing: items(json['requirementsMissing']),
      behind: items(json['requirementsBehind']),
    );
  }
}
