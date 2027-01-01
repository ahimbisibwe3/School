import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/setup_provider.dart';
import 'providers/student_provider.dart';
import 'providers/enrolled_students_provider.dart';
import 'providers/tutor_provider.dart';
import 'providers/content_provider.dart';
import 'widgets/common/desktop_frame.dart';
import 'widgets/common/offline_banner.dart';
import 'widgets/common/student_access_watcher.dart';
import 'widgets/common/session_watcher.dart';
import 'widgets/staff/phone_prompt.dart';

/// App root: providers and router, kept apart from main() for testing.
class SchoolApp extends StatelessWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // The router guard reads Auth and Student providers, so they live here.
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SetupProvider()),
        // Follows the sign-in: a student account steps through link and PIN.
        ChangeNotifierProvider(
          create: (context) =>
              StudentProvider()..bindTo(context.read<AuthProvider>()),
        ),
        // The students in a class, loaded once and shared by the class lists.
        ChangeNotifierProvider(
          create: (context) => EnrolledStudentsProvider()
            ..bindTo(context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => TutorProvider()),
        ChangeNotifierProvider(create: (_) => ContentProvider()),
      ],
      child: Builder(
        builder: (context) {
          // Built once per provider pair; refreshListenable handles later
          // changes.
          final router = buildAppRouter(
            authProvider: context.read<AuthProvider>(),
            studentProvider: context.read<StudentProvider>(),
            setupProvider: context.read<SetupProvider>(),
          );

          return MaterialApp.router(
            title: 'CONFIGSCH Mobile App',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            // Follow the system light/dark setting live.
            themeMode: ThemeMode.system,
            routerConfig: router,
            builder: (context, child) {
              final signedIn = context.select<AuthProvider, bool>(
                (a) => a.resolvedRole != null || a.isStudentAccount,
              );
              return SessionWatcher(
                child: StudentAccessWatcher(
                child: OfflineBanner(
                  child: PhonePrompt(
                    child: DesktopFrame(
                      enabled: signedIn,
                      // Keeps every screen clear of the phone's navigation
                      // buttons or gesture bar. SafeArea hands its children a
                      // zero bottom inset, so screens with their own SafeArea
                      // are not padded twice, and it drops out while the
                      // keyboard is open.
                      child: ColoredBox(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: SafeArea(
                          top: false,
                          left: false,
                          right: false,
                          child: child ?? const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
