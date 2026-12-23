import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/student_record.dart';
import '../data/repositories/student_repository.dart';
import 'auth_provider.dart';

/// The students in a class, loaded once per sign-in and shared by every
/// screen that lists classes. Without it each screen opens its own listener on
/// the whole students collection, and at a thousand students that is a
/// thousand reads every time a screen opens. Starts on the first [watch],
/// stops at sign-out.
class EnrolledStudentsProvider extends ChangeNotifier {
  EnrolledStudentsProvider({StudentRepository? repository})
      : _repository = repository ?? StudentRepository();

  final StudentRepository _repository;
  final _updates = StreamController<List<StudentRecord>>.broadcast();
  StreamSubscription<List<StudentRecord>>? _subscription;
  List<StudentRecord>? _latest;
  AuthProvider? _auth;
  String? _uid;

  /// Follows the sign-in: another account, or none, drops the loaded students.
  void bindTo(AuthProvider auth) {
    _auth?.removeListener(_onAuthChanged);
    _auth = auth;
    _uid = auth.firebaseUser?.uid;
    auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final uid = _auth?.firebaseUser?.uid;
    if (uid == _uid) return;
    _uid = uid;
    _stop();
  }

  void _start() {
    if (_subscription != null || _uid == null) return;
    _subscription = _repository.watchEnrolled().listen(
      (students) {
        _latest = students;
        _updates.add(students);
      },
      onError: (Object error, StackTrace stack) {
        // The next watch() tries again.
        _subscription = null;
        _updates.addError(error, stack);
      },
    );
  }

  void _stop() {
    _subscription?.cancel();
    _subscription = null;
    _latest = null;
  }

  /// The students now, then every change. Many screens may watch at once.
  Stream<List<StudentRecord>> watch() {
    late final StreamController<List<StudentRecord>> controller;
    StreamSubscription<List<StudentRecord>>? follow;
    controller = StreamController<List<StudentRecord>>(
      onListen: () {
        _start();
        final latest = _latest;
        if (latest != null) controller.add(latest);
        follow = _updates.stream.listen(controller.add, onError: controller.addError);
      },
      onCancel: () => follow?.cancel(),
    );
    return controller.stream;
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    _stop();
    _updates.close();
    super.dispose();
  }
}
