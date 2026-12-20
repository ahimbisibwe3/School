import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/services/auth_links.dart';

void main() {
  test('with no domain given the standard Firebase email is used', () {
    expect(authActionSettings(invite: true, base: ''), isNull);
  });

  test('an invite and a reset point at the handler with their kind', () {
    final invite = authActionSettings(invite: true, base: 'https://auth.example.org');
    final reset = authActionSettings(invite: false, base: 'https://auth.example.org/');
    expect(invite!.url, 'https://auth.example.org/done?kind=invite');
    expect(reset!.url, 'https://auth.example.org/done?kind=reset');
    expect(invite.handleCodeInApp, isFalse);
  });

  test('the app points at the school auth domain', () {
    expect(kAuthLinkBase, 'https://auth.editpro.site');
    expect(authActionSettings(invite: true)!.url,
        'https://auth.editpro.site/done?kind=invite');
  });
}
