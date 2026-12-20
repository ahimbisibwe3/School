import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/errors/app_failure.dart';
import 'package:configsch_mobile_app/data/services/connectivity_guard.dart';

void main() {
  final original = ConnectivityGuard.check;
  tearDown(() => ConnectivityGuard.check = original);

  test('stops with a plain message when there is no connection', () async {
    ConnectivityGuard.check = () async => [ConnectivityResult.none];
    await expectLater(
      ConnectivityGuard.requireOnline(),
      throwsA(isA<OfflineFailure>().having(
        (e) => e.message,
        'message',
        contains('internet'),
      )),
    );
  });

  test('lets the action through on wifi or mobile data', () async {
    ConnectivityGuard.check = () async => [ConnectivityResult.wifi];
    await ConnectivityGuard.requireOnline();
    ConnectivityGuard.check = () async => [ConnectivityResult.mobile];
    await ConnectivityGuard.requireOnline();
  });

  test('one working link is enough', () async {
    ConnectivityGuard.check =
        () async => [ConnectivityResult.none, ConnectivityResult.wifi];
    await ConnectivityGuard.requireOnline();
  });

  test('if the phone cannot tell, the action is not blocked', () async {
    ConnectivityGuard.check = () async => throw Exception('no plugin');
    await ConnectivityGuard.requireOnline();
  });
}
