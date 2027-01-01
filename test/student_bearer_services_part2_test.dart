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
  group('FeeLookupService', () {
    test(
      'a student sends the Bearer token and only the payment code',
      () async {
        late http.Request seen;
        final service = FeeLookupService(
          client: MockClient((request) async {
            seen = request;
            return hJson({'records': []});
          }),
          baseUrl: 'https://worker.example',
          idToken: () async => 'id-token',
        );

        final fees = await service.forStudent('ab12cd');

        expect(fees, isEmpty);
        expect(seen.url.path, '/fees');
        expect(seen.headers['Authorization'], 'Bearer id-token');
        final body = jsonDecode(seen.body) as Map<String, dynamic>;
        expect(body.keys, ['code']);
        expect(body.containsKey('admissionNumber'), isFalse);
      },
    );

    test(
      'a signed-in student needs no payment code: only the token is sent',
      () async {
        late http.Request seen;
        final service = FeeLookupService(
          client: MockClient((request) async {
            seen = request;
            return hJson({'records': []});
          }),
          baseUrl: 'https://worker.example',
          idToken: () async => 'id-token',
        );

        await service.forStudent();

        expect(seen.headers['Authorization'], 'Bearer id-token');
        expect(jsonDecode(seen.body), isEmpty);
      },
    );

    test('a student with no sign-in sends nothing', () async {
      var called = false;
      final service = FeeLookupService(
        client: MockClient((request) async {
          called = true;
          return hJson({'records': []});
        }),
        baseUrl: 'https://worker.example',
        idToken: () async => null,
      );

      await expectLater(
        service.forStudent('AB12CD'),
        throwsA(isA<UnauthorizedActionFailure>()),
      );
      expect(called, isFalse);
    });

    test('a parent with no account sends no token', () async {
      late http.Request seen;
      final service = FeeLookupService(
        client: MockClient((request) async {
          seen = request;
          return hJson({'records': []});
        }),
        baseUrl: 'https://worker.example',
        idToken: () async => 'id-token',
      );

      await service.withAnswers('AB12CD', 'A Guardian', {});

      expect(seen.headers.containsKey('Authorization'), isFalse);
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['guardian'], 'A Guardian');
      expect(body.containsKey('admissionNumber'), isFalse);
    });
  });
}
