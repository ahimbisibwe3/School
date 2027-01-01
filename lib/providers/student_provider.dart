import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';

import '../core/errors/app_failure.dart';
import '../core/utils/admission_number.dart';
import '../data/models/student_record.dart';
import '../data/repositories/student_link_repository.dart';
import '../data/repositories/student_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/student_account_api.dart';
import 'auth_provider.dart';

part 'student_provider_steps.dart';
part 'student_provider_stage.dart';
part 'student_provider_show.dart';
part 'student_provider_enter.dart';
part 'student_provider_account.dart';
part 'student_provider_recheck.dart';
part 'student_provider_sync.dart';

/// A student's account: Google or email sign-in, tied to an admission number by
/// the one-time activation code. A linked account is the way in; there is no
/// PIN.
class StudentProvider extends ChangeNotifier {
  final StudentAccountApi _api;
  final StudentLinkRepository _links;
  final StudentRepository _students;
  final Future<void> Function() _refreshToken;
  final Future<bool> Function() _refreshEmailVerified;
  final Future<void> Function() _sendVerification;

  AuthProvider? _auth;

  StudentProvider({
    StudentAccountApi? api,
    StudentLinkRepository? links,
    StudentRepository? repository,
    Future<void> Function()? refreshToken,
    Future<bool> Function()? refreshEmailVerified,
    Future<void> Function()? sendVerification,
  }) : _api = api ?? StudentAccountApi(),
       _links = links ?? StudentLinkRepository(),
       _students = repository ?? StudentRepository(),
       _refreshToken = refreshToken ?? _forceNewToken,
       _refreshEmailVerified =
           refreshEmailVerified ?? (() => AuthService().refreshEmailVerified()),
       _sendVerification =
           sendVerification ?? (() => AuthService().sendEmailVerification());

  static Future<void> _forceNewToken() async {
    await FirebaseAuth.instance.currentUser?.getIdToken(true);
  }

  StudentStage _stage = StudentStage.signedOut;
  String? _uid;
  bool _emailVerified = true;
  bool _isRestoring = true;
  bool _busy = false;
  bool _checkingAccess = false;
  int _run = 0;
  AppFailure? _lastError;
  StudentRecord? _currentStudent;

  // A parent or guardian's read-only session: the students record id.
  String? _guardianOfId;
  bool get isGuardian => _guardianOfId != null;

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
    _api.close();
    super.dispose();
  }
}
