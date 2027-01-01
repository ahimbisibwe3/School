import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/services/saved_login.dart';

void main() {
  test('a saved login survives being written and read', () {
    const login = SavedLogin(email: 'a@b.com', password: 'pw1', door: 'staff');
    final back = SavedLogin.fromJson(login.toJson());
    expect(back?.email, 'a@b.com');
    expect(back?.password, 'pw1');
    expect(back?.door, 'staff');
  });

  test('anything incomplete or damaged reads as nothing saved', () {
    expect(SavedLogin.fromJson(null), isNull);
    expect(SavedLogin.fromJson('not json'), isNull);
    expect(SavedLogin.fromJson('[1,2]'), isNull);
    expect(SavedLogin.fromJson('{"email":"a@b.com","door":"staff"}'), isNull);
    expect(
      SavedLogin.fromJson('{"email":"","password":"x","door":"staff"}'),
      isNull,
    );
  });
}
