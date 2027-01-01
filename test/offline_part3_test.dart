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
  group('offline banner', () {
    Widget app(Stream<List<ConnectivityResult>> changes,
            List<ConnectivityResult> start) =>
        MaterialApp(
          home: OfflineBanner(
            changes: changes,
            initial: Future.value(start),
            child: const Scaffold(body: Text('Screen')),
          ),
        );

    testWidgets('hidden online, shown with no connection, hidden again',
        (tester) async {
      final changes = StreamController<List<ConnectivityResult>>();
      await tester.pumpWidget(app(changes.stream, [ConnectivityResult.wifi]));
      await tester.pump();
      expect(find.text('Offline: showing saved data'), findsNothing);

      changes.add([ConnectivityResult.none]);
      // A zero duration lets the stream event arrive before the frame is built.
      await tester.pump(Duration.zero);
      expect(find.text('Offline: showing saved data'), findsOneWidget);
      expect(find.text('Screen'), findsOneWidget);

      changes.add([ConnectivityResult.mobile]);
      await tester.pump(Duration.zero);
      expect(find.text('Offline: showing saved data'), findsNothing);
      await changes.close();
    });

    testWidgets('shown at once when the app opens with no connection',
        (tester) async {
      final changes = StreamController<List<ConnectivityResult>>();
      await tester.pumpWidget(app(changes.stream, [ConnectivityResult.none]));
      await tester.pump();
      expect(find.text('Offline: showing saved data'), findsOneWidget);
      await changes.close();
    });
  });
}
