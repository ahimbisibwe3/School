import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/services/session_policy.dart';

void main() {
  const hour = 60 * 60 * 1000;
  const last = SessionStamp(7, 5 * hour);

  test('a signed-in phone used a minute ago stays signed in', () {
    expect(
      sessionExpired(last: last, now: const SessionStamp(7, 5 * hour + 60000)),
      isFalse,
    );
  });

  test('an hour without use signs out, just under an hour does not', () {
    expect(
      sessionExpired(last: last, now: const SessionStamp(7, 6 * hour - 1)),
      isFalse,
    );
    expect(
      sessionExpired(last: last, now: const SessionStamp(7, 6 * hour)),
      isTrue,
    );
  });

  test('a restart signs out, however recent the last use', () {
    expect(
      sessionExpired(last: last, now: const SessionStamp(8, 5 * hour + 1000)),
      isTrue,
    );
  });

  test('a restart shows even when the boot count is not available', () {
    const unknown = SessionStamp(-1, 5 * hour);
    expect(
      sessionExpired(last: unknown, now: const SessionStamp(-1, 1000)),
      isTrue,
    );
  });

  test('nothing recorded yet does not sign anyone out', () {
    expect(
      sessionExpired(last: null, now: const SessionStamp(7, 9 * hour)),
      isFalse,
    );
  });

  test('the limit can be changed', () {
    expect(
      sessionExpired(
        last: last,
        now: const SessionStamp(7, 5 * hour + 120000),
        limit: const Duration(minutes: 1),
      ),
      isTrue,
    );
  });
}
