// ignore_for_file: unused_import
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:school_app/core/errors/app_failure.dart';
import 'package:school_app/data/services/fee_lookup_service.dart';
import 'package:school_app/data/services/uhpab_service.dart';

// Phase 3.5 step 3: students are known by their sign-in token. The number is
// never sent; the Worker takes it from the account's link.
import 'student_bearer_services_helpers.dart';

void main() {
  group('UhpabService', () {
    test('sends the Bearer token and no admission number', () async {
      late http.Request seen;
      final service = UhpabService(
        client: MockClient((request) async {
          seen = request;
          return hJson({'blocked': false, 'units': [], 'documents': []});
        }),
        baseUrl: 'https://worker.example',
        idToken: () async => 'id-token',
      );

      final results = await service.forStudent();

      expect(results.isEmpty, isTrue);
      expect(seen.method, 'POST');
      expect(seen.url.path, '/uhpab');
      expect(seen.headers['Authorization'], 'Bearer id-token');
      expect(seen.headers.containsKey('X-Admission-Number'), isFalse);
      expect(jsonDecode(seen.body), isEmpty);
    });

    test('no sign-in sends nothing', () async {
      var called = false;
      final service = UhpabService(
        client: MockClient((request) async {
          called = true;
          return hJson({});
        }),
        baseUrl: 'https://worker.example',
        idToken: () async => null,
      );

      await expectLater(
        service.forStudent(),
        throwsA(isA<UnauthorizedActionFailure>()),
      );
      expect(called, isFalse);
    });

    test('shows the Worker refusal, such as a missing PIN session', () async {
      final service = UhpabService(
        client: MockClient(
          (_) async => hJson({'error': 'Enter your PIN to continue.'}, 403),
        ),
        baseUrl: 'https://worker.example',
        idToken: () async => 'id-token',
      );

      await expectLater(
        service.forStudent(),
        throwsA(
          isA<CourseworkFailure>().having(
            (e) => e.message,
            'message',
            'Enter your PIN to continue.',
          ),
        ),
      );
    });
  });
}
