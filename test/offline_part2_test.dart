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
  group('sign-out cleanup', () {
    late Directory root;
    late Directory documents;
    late Directory temp;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('school_offline_');
      documents = await Directory('${root.path}/documents').create();
      temp = await Directory('${root.path}/temp').create();
      PathProviderPlatform.instance = FakePaths(documents.path, temp.path);
      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() => root.delete(recursive: true));

    test('downloaded files go; folders other packages keep stay', () async {
      await File('${documents.path}/notes.pdf').writeAsString('a');
      await File('${temp.path}/result.pdf').writeAsString('b');
      final kept = await Directory('${temp.path}/libCachedImageData').create();
      await File('${kept.path}/image.bin').writeAsString('c');

      await LocalDataCleaner.deleteDownloadedFiles();

      expect(File('${documents.path}/notes.pdf').existsSync(), isFalse);
      expect(File('${temp.path}/result.pdf').existsSync(), isFalse);
      expect(File('${kept.path}/image.bin').existsSync(), isTrue);
    });

    test('signing out removes files and marks saved records to be cleared',
        () async {
      await File('${documents.path}/notes.pdf').writeAsString('a');

      await LocalDataCleaner.afterSignOut();

      expect(File('${documents.path}/notes.pdf').existsSync(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('wipe_saved_records_pending'), isTrue);
    });

    test('signing back in as the same person cancels the clearing', () async {
      await LocalDataCleaner.afterSignOut(uid: 'tutor1');
      await LocalDataCleaner.afterSignIn('tutor1');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('wipe_saved_records_pending'), isNull);
    });

    test('someone else signing in leaves the clearing in place', () async {
      await LocalDataCleaner.afterSignOut(uid: 'tutor1');
      await LocalDataCleaner.afterSignIn('bursar1');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('wipe_saved_records_pending'), isTrue);
    });

    test('changes not sent yet: records are kept, files still go', () async {
      await File('${documents.path}/notes.pdf').writeAsString('a');

      await LocalDataCleaner.afterSignOut(uid: 'tutor1', keepRecords: true);

      expect(File('${documents.path}/notes.pdf').existsSync(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('wipe_saved_records_pending'), isNull);
    });

    test('with Firestore not running there is nothing to wait for', () async {
      expect(await LocalDataCleaner.pendingWritesSent(), isTrue);
    });
  });
}
