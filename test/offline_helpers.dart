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

class FakeUser implements User {
  FakeUser(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthService implements AuthService {
  final _controller = StreamController<User?>.broadcast();

  @override
  Stream<User?> get authStateChanges => _controller.stream;

  /// An earlier session coming back when the app opens.
  void restore(String uid) => _controller.add(FakeUser(uid));

  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final user = FakeUser('bursar1');
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async => _controller.add(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeStaffRepository implements StaffRepository {
  final bool offlineNothingSaved;
  final reads = <bool>[];
  FakeStaffRepository({this.offlineNothingSaved = false});

  @override
  Future<StaffAccount?> getStaffById(String uid,
      {bool cacheFirst = false}) async {
    reads.add(cacheFirst);
    if (offlineNothingSaved) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    return StaffAccount(
      id: uid,
      name: 'Bursar',
      email: 'bursar@school.test',
      role: UserRole.bursar,
      status: StaffStatus.active,
    );
  }

  @override
  Stream<StaffAccount?> watchStaffById(String uid) => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePaths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String documents;
  final String temp;
  FakePaths(this.documents, this.temp);

  @override
  Future<String?> getApplicationDocumentsPath() async => documents;

  @override
  Future<String?> getTemporaryPath() async => temp;
}

Future<void> settle() => pumpEventQueue(times: 50);
