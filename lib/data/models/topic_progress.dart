import 'package:cloud_firestore/cloud_firestore.dart';

/// How far one topic (or a whole undivided subject) has been taught.
class TopicProgress {
  final String subjectId;

  /// Null for a subject that is not divided into topics.
  final String? topic;

  /// 0 (not started) to 100 (finished).
  final int percent;

  const TopicProgress({
    required this.subjectId,
    required this.percent,
    this.topic,
  });

  bool get isFinished => percent >= 100;

  /// Doc ID; mirrors isProgressTarget() in rules ('/' is escaped).
  static String idFor(String subjectId, String? topic) => topic == null
      ? subjectId
      : '${subjectId}__${topic.replaceAll('%', '%25').replaceAll('/', '%2F')}';

  factory TopicProgress.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TopicProgress(
      subjectId: data['subjectId'] as String,
      topic: data['topic'] as String?,
      percent: ((data['percent'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
    );
  }
}

/// "Finished", "Not started" or "Unfinished · 40%".
String progressLabel(int percent) {
  if (percent >= 100) return 'Finished';
  if (percent <= 0) return 'Not started';
  return 'Unfinished · $percent%';
}

/// The percentage recorded for [topic] in [records]; 0 if never marked.
int percentFor(Iterable<TopicProgress> records, String? topic) {
  for (final r in records) {
    if (r.topic == topic) return r.percent;
  }
  return 0;
}

/// Average over current topics (unmarked = 0), or the single record. Rounded
/// down.
int subjectTotal(List<String> topics, Iterable<TopicProgress> records) {
  if (topics.isEmpty) return percentFor(records, null);
  var sum = 0;
  for (final t in topics) {
    sum += percentFor(records, t);
  }
  return sum ~/ topics.length;
}
