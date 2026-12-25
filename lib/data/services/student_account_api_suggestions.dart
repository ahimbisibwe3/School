part of 'student_account_api.dart';

/// Someone the suggestion box can be written to.
class SuggestionRecipient {
  final String uid;
  final String name;
  final String role;
  const SuggestionRecipient(this.uid, this.name, this.role);
}

/// Suggestion box calls, for students and parents (and the replies of the
/// staff and tutors written to). The Worker checks every one.
extension StudentAccountSuggestionCalls on StudentAccountApi {
  Future<List<SuggestionRecipient>> suggestionRecipients() async {
    final data = await _send('GET', '/suggestions/recipients');
    return [
      for (final r in (data['recipients'] as List).cast<Map<String, dynamic>>())
        SuggestionRecipient(
            r['uid'] as String, r['name'] as String? ?? '', r['role'] as String),
    ];
  }

  Future<List<Suggestion>> mySuggestions() async {
    final data = await _send('GET', '/suggestions');
    return [
      for (final s in (data['suggestions'] as List).cast<Map<String, dynamic>>())
        Suggestion.fromJson(s),
    ];
  }

  Future<void> sendSuggestion({
    required String toUid,
    required String subject,
    required String body,
  }) async {
    await _send('POST', '/suggestions',
        body: {'toUid': toUid, 'subject': subject, 'body': body});
  }

  Future<void> replyToSuggestion(String id, String body) async {
    await _send('POST', '/suggestions/$id/reply', body: {'body': body});
  }

  Future<void> withdrawSuggestion(String id) async {
    await _send('POST', '/suggestions/$id/withdraw');
  }

  Future<void> markSuggestionSeen(String id) async {
    await _send('POST', '/suggestions/$id/seen');
  }

  /// The person written to answers.
  Future<void> staffReplyToSuggestion(String id, String body) async {
    await _send('POST', '/suggestions/$id/staff-reply', body: {'body': body});
  }

  /// The person written to marks it 'seen' or 'resolved'.
  Future<void> setSuggestionStatus(String id, String status) async {
    await _send('POST', '/suggestions/$id/status', body: {'status': status});
  }
}
