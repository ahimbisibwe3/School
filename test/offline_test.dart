// ignore_for_file: unused_import
import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:school_app/core/constants/user_role.dart';
import 'package:school_app/data/models/staff_account.dart';
import 'package:school_app/data/repositories/staff_repository.dart';
import 'package:school_app/data/services/auth_service.dart';
import 'package:school_app/data/services/local_data_cleaner.dart';
import 'package:school_app/providers/auth_provider.dart';
import 'package:school_app/widgets/common/offline_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'offline_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('signed-in session on app start', () {
    test('a restored session reads its own record from the saved copy first',
        () async {
      final auth = FakeAuthService();
      final staff = FakeStaffRepository();
      final provider = AuthProvider(
        authService: auth,
        staffRepository: staff,
      );
      auth.restore('bursar1');
      await settle();

      expect(staff.reads, [true]);
      expect(provider.resolvedRole, UserRole.bursar);
      expect(provider.isUsableStaffSession, isTrue);
    });

    test('a fresh sign-in always asks for the live record', () async {
      final staff = FakeStaffRepository();
      final provider = AuthProvider(
        authService: FakeAuthService(),
        staffRepository: staff,
      );
      await provider.signIn(
        email: 'bursar@school.test',
        password: 'x',
        door: LoginDoor.staff,
      );
      await settle();

      expect(staff.reads, [false]);
      expect(provider.resolvedRole, UserRole.bursar);
    });

    test('offline with nothing saved explains itself, not a raw error',
        () async {
      final auth = FakeAuthService();
      final provider = AuthProvider(
        authService: auth,
        staffRepository: FakeStaffRepository(offlineNothingSaved: true),
      );
      auth.restore('bursar1');
      await settle();

      expect(provider.resolvedRole, isNull);
      expect(provider.lastError?.message, contains('offline'));
      expect(provider.lastError?.message, isNot(contains('cloud_firestore')));
    });
  });
}
