import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/student_provider.dart';

/// Keeps asking a signed-in student (or guardian) whether the account is still
/// allowed: when the app comes back to the front, and every few minutes while
/// it stays open. A terminated student then reaches the blocked screen without
/// closing the app. It does nothing for anyone else, and costs one read.
class StudentAccessWatcher extends StatefulWidget {
  final Widget child;
  final Duration every;
  const StudentAccessWatcher({
    super.key,
    required this.child,
    this.every = const Duration(minutes: 3),
  });

  @override
  State<StudentAccessWatcher> createState() => _StudentAccessWatcherState();
}

class _StudentAccessWatcherState extends State<StudentAccessWatcher>
    with WidgetsBindingObserver {
  Timer? _timer;

  void _check() => context.read<StudentProvider>().recheckAccess();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(widget.every, (_) => _check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
