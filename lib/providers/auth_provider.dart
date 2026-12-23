import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/services/auth_links.dart';

import '../data/services/student_topics.dart';
import '../data/services/account_lock.dart';
import '../data/services/auth_service.dart';
import '../data/repositories/staff_repository.dart';
import '../data/repositories/tutor_repository.dart';
import '../data/repositories/staff_application_repository.dart';
import '../data/repositories/registration_repository.dart';
import '../data/repositories/student_link_repository.dart';
import '../data/models/staff_application.dart';
import '../data/models/staff_account.dart';
import '../data/models/tutor_account.dart';
import '../data/services/local_data_cleaner.dart';
import '../data/services/notification_service.dart';
import '../core/constants/staff_roles.dart';
import '../core/constants/user_role.dart';
import '../core/errors/app_failure.dart';

part 'auth_role_resolution.dart';
part 'auth_role_steps.dart';
part 'auth_provider_firebase_user.dart';
part 'auth_provider_register_tutor.dart';
part 'auth_provider_register_applicant.dart';
part 'auth_provider_complete_google_registration.dart';
part 'auth_provider_reapply.dart';
part 'auth_provider_sign_in_with_google.dart';
part 'auth_role_resolution_watch_own_staff.dart';

/// Login used. The account decides the screen, never a pick, and no role is
/// named in an error. Null = a restored session. [student] is the Student
/// sign-in: an account with no staff, tutor or application record is a student
/// account there (never a staff registration).
enum LoginDoor { staff, student }

/// Signed-in staff or tutor and role (from `staff`, else `tutors`). A person
/// with neither is a student account: the student steps are StudentProvider's.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final StaffRepository _staffRepository;
  final TutorRepository _tutorRepository;
  final StaffApplicationRepository _applicationRepository;

  /// Whether new people may still register (tests pass their own).
  final Future<bool> Function() _registrationOpen;

  /// Whether this account is already tied to an admission number.
  final Future<bool> Function(String uid) _hasStudentLink;

  /// Keeps a device and account either staff or student.
  final AccountLock _accountLock;

  AuthProvider({
    AccountLock? accountLock,
    AuthService? authService,
    StaffRepository? staffRepository,
    TutorRepository? tutorRepository,
    StaffApplicationRepository? applicationRepository,
    Future<bool> Function()? registrationOpen,
    Future<bool> Function(String uid)? hasStudentLink,
  }) : _accountLock = accountLock ?? AccountLock(),
       _registrationOpen =
           registrationOpen ?? (() => RegistrationRepository().fetchOpen()),
       _hasStudentLink =
           hasStudentLink ?? ((uid) => StudentLinkRepository().hasLink(uid)),
       _authService = authService ?? AuthService(),
       _staffRepository = staffRepository ?? StaffRepository(),
       _tutorRepository = tutorRepository ?? TutorRepository(),
       _applicationRepository =
           applicationRepository ?? StaffApplicationRepository() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  User? _firebaseUser;
  UserRole? _resolvedRole;
  StaffAccount? _staffAccount;
  TutorAccount? _tutorAccount;
  StaffApplication? _application;
  bool _registering = false;
  bool _isResolving = false;
  AppFailure? _lastError;

  // Survives the sign-out it causes.
  AppFailure? _errorAfterSignOut;

  // Door used for this sign-in.
  LoginDoor? _selectedDoor;

  // This sign-in was with Google, so a missing account can be created.
  bool _viaGoogle = false;

  // Signed in with Google, no account yet, registration open: the person
  // finishes Create account without a password.
  bool _awaitingRegistration = false;

  // Signed in with no staff, tutor or application record, through the Student
  // door or with a student link: a student account, whose steps (link, PIN)
  // are StudentProvider's.
  bool _studentAccount = false;

  // A parent or guardian's read-only session: the student it is for, from the
  // Worker's custom-token claims. Null for everyone else.
  String? _guardianOfId;
  String _guardianName = '';

  // Live own record, so role changes apply at once.
  StreamSubscription<StaffAccount?>? _staffWatch;
  StreamSubscription<TutorAccount?>? _tutorWatch;
  StreamSubscription<StaffApplication?>? _applicationWatch;
}
