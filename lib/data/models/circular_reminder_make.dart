part of 'circular_reminder.dart';

CircularReminder _reminderCompute(
  String semester,
  String paymentNumber,
  int seq,
  String classKey,
  int tuition,
  int paid,
  List<CircularRequirement> required,
  CircularReceipt? receipt,
  CarriedBalance? balance,
  String note,
) =>
      CircularReminder(
        semester: semester,
        paymentNumber: paymentNumber,
        seq: seq,
        classKey: classKey,
        tuitionOwed: tuition > paid ? tuition - paid : 0,
        tuitionBehind: balance?.tuitionBehind ?? 0,
        requirementsMissing: [
          for (final r in receipt?.missing(required) ?? required)
            PendingItem(name: r.name, quantity: r.quantity),
        ],
        requirementsBehind: [
          for (final b in balance?.requirementsBehind ?? const <BalanceItem>[])
            PendingItem(name: b.name, quantity: '${b.quantity}'),
        ],
        note: note.trim(),
      );

CircularReminder _reminderFromMap(Map<String, dynamic> m, DateTime? sentAt) {
    List<PendingItem> items(Object? v) => [
          for (final i in v as List? ?? const [])
            PendingItem.fromMap(Map<String, dynamic>.from(i as Map)),
        ];
    return CircularReminder(
      semester: m['semester'] as String,
      paymentNumber: m['paymentNumber'] as String,
      seq: (m['seq'] as num).toInt(),
      classKey: m['classKey'] as String? ?? '',
      tuitionOwed: (m['tuitionOwed'] as num?)?.toInt() ?? 0,
      tuitionBehind: (m['tuitionBehind'] as num?)?.toInt() ?? 0,
      requirementsMissing: items(m['requirementsMissing']),
      requirementsBehind: items(m['requirementsBehind']),
      note: m['note'] as String? ?? '',
      sentAt: sentAt,
    );
}

List<String> _reminderProblems(CircularReminder r) => [
        if (!Circular.isCircularId(r.semester))
          'Use the month the circular is for, like 2027-09.',
        if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(r.paymentNumber))
          'Enter the payment code (4 to 10 letters or digits).',
        if (r.seq < 1 || r.seq > CircularReminder.maxPerStudent)
          'A student can be sent at most ${CircularReminder.maxPerStudent} reminders.',
        if (r.classKey.isEmpty) 'Say which class the student is in.',
        if (r.isEmpty) 'This student owes nothing, so there is nothing to send.',
        if (r.tuitionOwed < 0 ||
            r.tuitionOwed > 1000000000 ||
            r.tuitionBehind < 0 ||
            r.tuitionBehind > 1000000000)
          'An amount is out of range.',
        if (r.requirementsMissing.length > 40 || r.requirementsBehind.length > 40)
          'Too many items are listed (up to 40).',
        if (r.note.length > 300) 'The note is longer than 300 characters.',
      ];
