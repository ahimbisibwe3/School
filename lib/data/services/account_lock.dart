import '../../core/errors/app_failure.dart';
import 'device_identity.dart';
import 'student_account_api.dart';

/// Records, on the Worker, whether this device and account are `staff`
/// (tutors included) or `student`. A device or account of one kind is refused
/// as the other until an admin resets the device.
class AccountLock {
  final StudentAccountApi Function() _api;
  final Future<String> Function() _deviceId;

  AccountLock({
    StudentAccountApi Function()? api,
    Future<String> Function()? deviceId,
  })  : _api = api ?? StudentAccountApi.new,
        _deviceId = deviceId ?? DeviceIdentity.id;

  /// Before an account is created. Throws only when the Worker refuses; if it
  /// cannot be asked, [record] decides afterwards.
  Future<void> check(String kind) => _run(
        (api, id) => api.checkKind(deviceId: id, kind: kind),
        mustSucceed: false,
      );

  /// After signing in. With [mustSucceed] (registration) any failure throws;
  /// otherwise only a refusal does, so an unreachable Worker does not lock
  /// everyone out.
  Future<void> record(String kind, {bool mustSucceed = false}) => _run(
        (api, id) => api.recordKind(deviceId: id, kind: kind),
        mustSucceed: mustSucceed,
      );

  Future<void> _run(
    Future<void> Function(StudentAccountApi api, String deviceId) call, {
    required bool mustSucceed,
  }) async {
    StudentAccountApi? api;
    try {
      api = _api();
      await call(api, await _deviceId());
    } catch (e) {
      if (mustSucceed || (e is StudentAccountFailure && e.status == 403)) {
        if (e is AppFailure) rethrow;
        throw const UnknownFailure(
          'Could not check this device. Check your internet and try again.',
        );
      }
    } finally {
      api?.close();
    }
  }
}
