part of 'reentry.dart';

extension MovementEntryToMap on MovementEntry {
  /// What is stored, without the stamps.
  Map<String, Object> toMap() => {
        'kind': kind.name,
        'personId': personId,
        'studentName': studentName,
        'fromNumber': fromNumber,
        if (toNumber != null) 'toNumber': toNumber!,
        if (fromSet != null) 'fromSet': fromSet!,
        if (toSet != null) 'toSet': toSet!,
        if (toYear != null) 'toYear': toYear!,
        if (toSemester != null) 'toSemester': toSemester!,
        'reason': reason,
      };

  /// One line for the history, for example
  /// `Pushed back and re-entered: ADM-JULY26-CN-009 to ADM-JAN27-CN-004`.
  String get summary {
    final to = toNumber;
    final moved = to == null ? fromNumber : '$fromNumber to $to';
    return '${kind.label}: $moved';
  }
}
