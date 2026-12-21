part of 'pending_action_executor.dart';

/// Circular changes an assistant sent for approval. They run as the senior,
/// through the same repository methods the assistant used.
extension PendingActionExecutorCircular on PendingActionExecutor {
  Future<void>? _applyCircular(PendingType type, Map<String, dynamic> p) {
    final repo = CircularRepository();
    String text(String key) => p[key] as String;
    Map<String, dynamic> map(Object? v) => Map<String, dynamic>.from(v as Map);

    switch (type) {
      case PendingType.circularDraft:
        return repo.saveDraft(Circular.fromMap(text('semester'), p));
      case PendingType.circularClass:
        return repo.saveClass(text('semester'), CircularClass.fromMap(p));
      case PendingType.circularClassDelete:
        return repo.deleteClass(text('semester'), text('classKey'));
      case PendingType.circularDates:
        return repo.saveDates(
          text('semester'),
          text('classKey'),
          CircularDates.fromMap(p),
        );
      case PendingType.circularCopy:
        return repo.copyFromSemester(
          text('from'),
          text('to'),
          title: p['title'] as String?,
          classKeys: (p['classKeys'] as List?)?.cast<String>().toSet(),
          scope: p['scope'] == null
              ? null
              : CircularScope.fromKey(p['scope'] as String?),
          target: p['target'] as String?,
        );
      case PendingType.circularCopyClass:
        return repo.copyClass(text('semester'), text('from'), text('to'));
      case PendingType.circularPublish:
        return repo.publish(text('semester'));
      case PendingType.circularBalances:
        return repo.saveBalances([
          for (final b in p['balances'] as List) CarriedBalance.fromMap(map(b)),
        ]);
      case PendingType.circularReceipts:
        return repo.saveReceipt(
          CircularReceipt(
            semester: text('semester'),
            paymentNumber: text('paymentNumber'),
            items: {
              for (final e in map(p['items']).entries) e.key: e.value == true,
            },
          ),
        );
      case PendingType.circularIssue:
        return repo.issue(CircularIssue.fromMap(p));
      case PendingType.circularCorrect:
        return repo.correct(
          CircularIssue.fromMap(map(p['issue'])),
          text('reason'),
        );
      case PendingType.circularReminder:
        return repo.sendReminders([
          for (final r in p['reminders'] as List)
            CircularReminder.fromMap(map(r)),
        ]);
      default:
        return null;
    }
  }
}
