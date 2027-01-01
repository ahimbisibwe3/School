part of 'balance_suggestion.dart';

BalanceSuggestion _suggestBalance(
  String semester,
  String paymentNumber,
  CircularClass? block,
  List<StudentFee> fees,
  List<EarlierCircular> earlier,
) {
    final cutoff = block == null ? 1 << 30 : block.year * 10 + block.semester;
    var known = false;
    StudentFee? last;
    for (final f in fees) {
      final at = f.year * 10 + f.semester;
      if (f.paymentNumber != paymentNumber || at >= cutoff) continue;
      if (last == null || at > last.year * 10 + last.semester) last = f;
    }
    // Counts by [CircularRequirement.matchKey], and the name to show for each
    // (the newest circular's wording).
    final behind = <String, int>{};
    final shown = <String, String>{};
    // Every name a circular has listed, and the newest saved balance: what it
    // holds beyond those names was typed by hand.
    final listed = <String>{};
    CarriedBalance? typed;
    for (final e in earlier) {
      final saved = e.balance;
      if (saved != null &&
          saved.semester.compareTo(semester) < 0 &&
          (typed == null || saved.semester.compareTo(typed.semester) > 0)) {
        typed = saved;
      }
      final snap = e.issue.snapshot;
      if (e.issue.kind != IssueKind.built || snap == null) continue;
      if (e.issue.semester.compareTo(semester) >= 0) continue;
      final cls = snap['class'];
      final reqs = cls is Map ? cls['requirements'] : null;
      if (reqs is List) known = true;
      for (final r in reqs is List ? reqs : const []) {
        if (r is! Map) continue;
        final item = CircularRequirement.fromMap(Map<String, dynamic>.from(r));
        listed.add(item.key);
        final owed = item.count - (e.receipt?.brought(item) ?? 0);
        if (owed <= 0) continue;
        if (item.name.trim().isEmpty) continue;
        behind[item.key] = (behind[item.key] ?? 0) + owed;
        shown[item.key] = item.owedName;
      }
    }
    for (final i in typed?.requirementsBehind ?? const <BalanceItem>[]) {
      final key = CircularRequirement.matchKey(i.name);
      if (key.isEmpty || listed.contains(key)) continue;
      behind[key] = (behind[key] ?? 0) + i.quantity;
      shown[key] = i.name;
      known = true;
    }
    return BalanceSuggestion(
      tuitionBehind: last != null && last.balance > 0 ? last.balance : 0,
      tuitionFrom:
          last == null ? null : 'Year ${last.year}, semester ${last.semester}',
      requirementsBehind: [
        for (final e in behind.entries)
          BalanceItem(name: shown[e.key] ?? e.key, quantity: e.value),
      ],
      requirementsKnown: known,
    );
}
