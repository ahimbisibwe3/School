import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:configsch_mobile_app/core/errors/app_failure.dart';
import 'package:configsch_mobile_app/data/models/fee_view.dart';
import 'package:configsch_mobile_app/data/services/circular_lookup_service.dart';

import 'circular_view_test.dart' show workerJson;

void main() {
  late http.Request sent;

  CircularLookupService service(int status, Object body, {String? token}) =>
      CircularLookupService(
        baseUrl: 'https://worker.example/',
        idToken: () async => token,
        client: MockClient((request) async {
          sent = request;
          return http.Response(jsonEncode(body), status,
              headers: {'content-type': 'application/json'});
        }),
      );

  test('a parent posts the code, guardian and two answers, with no token',
      () async {
    final view = await service(200, workerJson()).withAnswers(
      'pn12345',
      ' John Okot ',
      {
        FeeQuestion.dateOfBirth: '2006-03-14',
        FeeQuestion.address: 'Pece, Gulu',
      },
    );
    expect(sent.url.toString(), 'https://worker.example/circular');
    expect(sent.headers.containsKey('Authorization'), isFalse);
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['code'], 'PN12345');
    expect(body['guardian'], 'John Okot');
    expect((body['answers'] as Map).keys, ['dateOfBirth', 'address']);
    expect(view.title, 'January 2027');
  });

  test('a signed-in student sends the token and only the code', () async {
    await service(200, workerJson(), token: 'abc').forStudent('PN12345');
    expect(sent.headers['Authorization'], 'Bearer abc');
    expect(jsonDecode(sent.body), {'code': 'PN12345'});
  });

  test('a student who is signed out is told to sign in again', () async {
    expect(
      service(200, workerJson()).forStudent('PN12345'),
      throwsA(isA<UnauthorizedActionFailure>()),
    );
  });

  test('the Worker\'s message is shown when the check fails', () async {
    final failing = service(403, {'error': 'Those details do not match.'});
    expect(
      failing.withAnswers('PN12345', 'x', {
        FeeQuestion.dateOfBirth: 'a',
        FeeQuestion.address: 'b',
      }),
      throwsA(isA<CircularFailure>()
          .having((f) => f.message, 'message', 'Those details do not match.')),
    );
  });

  test('a broken reply becomes a friendly failure', () async {
    final broken = CircularLookupService(
      baseUrl: 'https://worker.example',
      idToken: () async => 't',
      client: MockClient((_) async => http.Response('not json', 200)),
    );
    expect(broken.forStudent('PN12345'), throwsA(isA<CircularFailure>()));
  });
}
