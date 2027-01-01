import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/services/session_guard.dart';
import '../../data/services/session_policy.dart';
import '../../providers/auth_provider.dart';

/// Signs the person out after an hour without touching the screen, and again
/// when the app comes back to the front after the phone was idle for an hour
/// or restarted. Sits above every screen.
class SessionWatcher extends StatefulWidget {
  final Widget child;

  const SessionWatcher({super.key, required this.child});

  @override
  State<SessionWatcher> createState() => _SessionWatcherState();
}

class _SessionWatcherState extends State<SessionWatcher>
    with WidgetsBindingObserver {
  static const _saveEvery = Duration(seconds: 15);

  final _guard = SessionGuard();
  // Time since the last touch, and since the last time it was written down.
  final _sinceTouch = Stopwatch()..start();
  final _sinceSave = Stopwatch()..start();
  Timer? _timer;
  bool _wasSignedIn = false;
  // False until this sign-in has been recorded, so a record left from before
  // a restart is never read as this session's.
  bool _stamped = false;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _signedIn => context.read<AuthProvider>().isSignedIn;

  Future<void> _save() async {
    _sinceSave.reset();
    try {
      await _guard.stamp();
      _stamped = true;
    } on Exception {
      // The record could not be written; the next touch tries again.
    }
  }

  void _touch() {
    _sinceTouch.reset();
    if (_signedIn && _sinceSave.elapsed >= _saveEvery) _save();
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    _signingOut = true;
    _stamped = false;
    try {
      await context.read<AuthProvider>().signOut();
    } finally {
      _signingOut = false;
    }
  }

  void _tick() {
    if (!mounted || !_signedIn) return;
    if (_sinceTouch.elapsed >= sessionIdleLimit) {
      _signOut();
    } else {
      // Also counts the time spent in the background or asleep.
      _checkStored();
    }
  }

  Future<void> _checkStored() async {
    if (!mounted || !_signedIn || !_stamped) return;
    try {
      if (await _guard.expired() && mounted) await _signOut();
    } on Exception {
      // Cannot read the record now; the next check tries again.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkStored();
    // Written down at once, so the time away is counted from here.
    if (state == AppLifecycleState.paused && _signedIn && _stamped) _save();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AuthProvider, bool>((a) => a.isSignedIn);
    if (signedIn != _wasSignedIn) {
      _wasSignedIn = signedIn;
      if (signedIn) {
        _sinceTouch.reset();
        WidgetsBinding.instance.addPostFrameCallback((_) => _save());
      } else {
        _stamped = false;
      }
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _touch(),
      onPointerMove: (_) => _touch(),
      onPointerSignal: (_) => _touch(),
      child: widget.child,
    );
  }
}
