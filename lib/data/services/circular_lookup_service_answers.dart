part of 'circular_lookup_service.dart';

extension CircularLookupServiceAnswers on CircularLookupService {
  Future<Uint8List> Function() fileWithAnswers(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) =>
      () => _file(_answersBody(code, guardian, answers));

  Future<CircularView> withAnswers(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) => _ask(_answersBody(code, guardian, answers));

  Map<String, Object> _answersBody(
    String code,
    String guardian,
    Map<FeeQuestion, String> answers,
  ) => {
    'code': StudentFee.normalizeNumber(code),
    'guardian': guardian.trim(),
    'answers': {
      for (final entry in answers.entries) entry.key.name: entry.value.trim(),
    },
  };

  Future<Uint8List> _file(Map<String, Object> body, {String? token}) async {
    try {
      final response = await _client
          .post(
            Uri.parse(
              '${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/circular/file',
            ),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(minutes: 2));
      if (response.statusCode != 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
        throw CircularFailure(
          data['error'] as String? ?? 'Could not get the file. Try again.',
        );
      }
      return response.bodyBytes;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure(
        'Could not get the file. Check your connection and try again.',
      );
    }
  }

  Future<CircularView> _ask(Map<String, Object> body, {String? token}) async {
    if (_baseUrl.isEmpty) {
      throw const CircularFailure('The circular is not set up in this build.');
    }
    try {
      final response = await _client
          .post(
            Uri.parse('${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/circular'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw CircularFailure(
          data['error'] as String? ?? 'Could not load the circular. Try again.',
        );
      }
      return CircularView.fromJson(data);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const CircularFailure(
        'Could not load the circular. Check your connection and try again.',
      );
    }
  }
}
