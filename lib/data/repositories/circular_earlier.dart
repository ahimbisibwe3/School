import '../models/balance_suggestion.dart';
import 'circular_repository.dart';

/// The circulars given out before [semester] (a circular id), each with what
/// the student brought for it, by payment number. Drafts were never given.
Future<Map<String, List<EarlierCircular>>> loadEarlierCirculars(
  CircularRepository repository,
  String semester,
) async {
  final all = await repository.watchAll().first;
  final out = <String, List<EarlierCircular>>{};
  for (final c in all) {
    if (c.isDraft || c.semester.compareTo(semester) >= 0) continue;
    final issued = await repository.watchIssued(c.semester).first;
    final receipts = await repository.watchReceipts(c.semester).first;
    final balances = await repository.watchBalances(c.semester).first;
    for (final e in issued.entries) {
      (out[e.key] ??= [])
          .add(EarlierCircular(e.value, receipts[e.key], balances[e.key]));
    }
  }
  return out;
}
