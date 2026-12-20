import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/errors/app_failure.dart';

/// For actions that must reach the server before they count (money, approvals,
/// accounts, published results). Offline, a write would wait in the queue while
/// the screen spins, so these stop at once instead.
class ConnectivityGuard {
  /// Replaced in tests.
  static Future<List<ConnectivityResult>> Function() check =
      () => Connectivity().checkConnectivity();

  static Future<void> requireOnline() async {
    final List<ConnectivityResult> results;
    try {
      results = await check();
    } catch (_) {
      // Cannot tell: let the action try, the server still decides.
      return;
    }
    if (results.isNotEmpty &&
        results.every((r) => r == ConnectivityResult.none)) {
      throw const OfflineFailure();
    }
  }
}
