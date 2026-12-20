import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:configsch_mobile_app/data/services/student_account_api.dart';

// The app side of the Worker's /student endpoints: what is sent, and how each
// refusal is told apart.
StudentAccountApi _api(
  MockClient client, {
  Future<String?> Function()? token,
}) =>
    StudentAccountApi(
      client: client,
      idToken: token ?? () async => 'id-token',
      baseUrl: 'https://worker.example',
    );

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('status sends the Bearer token and reads the linked flag', () async {
    late http.Request seen;
    final api = _api(MockClient((request) async {
      seen = request;
      return _json({'linked': true});
    }));
    final status = await api.status();
    expect(seen.method, 'GET');
    expect(seen.url.path, '/student/status');
    expect(seen.headers['Authorization'], 'Bearer id-token');
    expect(status.linked, isTrue);
  });

  test('a mismatch, a taken number and a lockout keep their status', () async {
    for (final status in [401, 403, 409, 429]) {
      final api = _api(MockClient(
        (_) async => _json({'error': 'No.'}, status),
      ));
      await expectLater(
        api.status(),
        throwsA(
          isA<StudentAccountFailure>()
              .having((e) => e.status, 'status', status)
              .having((e) => e.message, 'message', 'No.'),
        ),
      );
    }
  });

  test('sign-out posts to /student/signout', () async {
    final seen = <String>[];
    final api = _api(MockClient((request) async {
      seen.add('${request.method} ${request.url.path} ${request.body}');
      return _json({'ok': true});
    }));
    await api.endSession();
    expect(seen, ['POST /student/signout {}']);
  });

  test('no network is status 0, not a refusal', () async {
    final api = _api(MockClient((_) async => throw http.ClientException('x')));
    await expectLater(
      api.status(),
      throwsA(isA<StudentAccountFailure>().having((e) => e.isOffline, 'offline', true)),
    );
  });

  test('without a sign-in nothing is sent', () async {
    var sent = false;
    final api = _api(
      MockClient((_) async {
        sent = true;
        return _json({});
      }),
      token: () async => null,
    );
    await expectLater(api.status(), throwsA(isA<StudentAccountFailure>()));
    expect(sent, isFalse);
  });
}
