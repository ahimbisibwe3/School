part of 'suggestion.dart';

/// One message in a suggestion's thread.
class SuggestionReply {
  final String id;

  /// 'staff', 'student' or 'guardian'.
  final String fromKind;
  final String fromName;
  final String body;
  final DateTime createdAt;

  const SuggestionReply({
    required this.id,
    required this.fromKind,
    required this.fromName,
    required this.body,
    required this.createdAt,
  });

  bool get fromSchool => fromKind == 'staff';

  factory SuggestionReply.fromMap(String id, Map<String, dynamic> d) =>
      SuggestionReply(
        id: id,
        fromKind: d['fromKind'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '',
        body: d['body'] as String? ?? '',
        createdAt: _time(d['createdAt']) ?? DateTime.now(),
      );
}
