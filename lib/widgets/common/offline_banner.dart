import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

/// A slim strip at the bottom of every screen while the phone has no
/// connection, so saved data is not mistaken for live data.
class OfflineBanner extends StatefulWidget {
  final Widget child;
  final Stream<List<ConnectivityResult>>? changes;
  final Future<List<ConnectivityResult>>? initial;

  /// [changes] and [initial] exist for tests; the app uses the real ones.
  const OfflineBanner({
    super.key,
    required this.child,
    this.changes,
    this.initial,
  });

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _offline = false;

  static bool _isOffline(List<ConnectivityResult> results) =>
      results.isEmpty || results.every((r) => r == ConnectivityResult.none);

  void _update(List<ConnectivityResult> results) {
    final offline = _isOffline(results);
    if (mounted && offline != _offline) setState(() => _offline = offline);
  }

  @override
  void initState() {
    super.initState();
    final connectivity = Connectivity();
    (widget.initial ?? connectivity.checkConnectivity())
        .then(_update)
        .catchError((_) {});
    _subscription =
        (widget.changes ?? connectivity.onConnectivityChanged).listen(
      _update,
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_offline) return widget.child;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          // The strip takes the bottom edge, so screens skip that inset.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: widget.child,
          ),
        ),
        Material(
          color: scheme.inverseSurface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_off, size: 16, color: scheme.onInverseSurface),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Offline: showing saved data',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onInverseSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
