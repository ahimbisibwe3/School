import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/errors/app_failure.dart';
import 'package:configsch_mobile_app/data/services/auth_service.dart';

void main() {
  group('googleSignInFailure', () {
    test('error 10 says the signing key is not registered', () {
      final f = googleSignInFailure(PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 10: ',
      ));
      expect(f!.message, contains('error 10'));
      expect(f.message, contains('SHA-1'));
      expect(f.message.toLowerCase(), isNot(contains('check your internet')));
    });

    test('error 7 and network_error mention the connection', () {
      final a = googleSignInFailure(PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 7: ',
      ));
      final b = googleSignInFailure(PlatformException(code: 'network_error'));
      expect(a!.message, contains('internet'));
      expect(b!.message, contains('internet'));
    });

    test('error 12500 points at Firebase setup', () {
      final f = googleSignInFailure(PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 12500: ',
      ));
      expect(f!.message, contains('12500'));
    });

    test('closing the picker is a cancel, not a failure', () {
      expect(
        googleSignInFailure(PlatformException(code: 'sign_in_canceled')),
        isNull,
      );
    });

    test('unknown errors keep their code and text', () {
      final f = googleSignInFailure(
        PlatformException(code: 'weird', message: 'boom'),
      );
      expect(f!.message, contains('weird'));
      expect(f.message, contains('boom'));
    });
  });

  group('firebaseAuthFailure', () {
    test('known codes get plain messages', () {
      expect(firebaseAuthFailure('too-many-requests', null).message,
          contains('Too many attempts'));
      expect(firebaseAuthFailure('user-disabled', null).message,
          contains('disabled'));
      expect(firebaseAuthFailure('wrong-password', null),
          isA<InvalidCredentialsFailure>());
    });

    test('unknown codes keep Firebase text and show the code', () {
      final f = firebaseAuthFailure('some-new-code', 'Something specific.');
      expect(f.message, 'Something specific. (some-new-code)');
    });
  });
}
