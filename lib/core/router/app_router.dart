import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/setup_provider.dart';
import '../../providers/student_provider.dart';
import 'router_guard.dart';
import 'routes/shared_routes.dart';
import 'routes/timetable_routes.dart';
import 'routes/staff_routes.dart';
import 'routes/registrar_routes.dart';
import 'routes/bursar_routes.dart';
import 'routes/tutor_routes.dart';
import 'routes/student_routes.dart';

/// Router setup.
GoRouter buildAppRouter({
  required AuthProvider authProvider,
  required StudentProvider studentProvider,
  required SetupProvider setupProvider,
}) {
  return GoRouter(
    initialLocation: AppRoutes.welcome,
    refreshListenable:
        Listenable.merge([authProvider, studentProvider, setupProvider]),
    redirect: (context, state) =>
        routerGuard(context, state, authProvider, studentProvider, setupProvider),
    routes: [
      ...sharedRoutes(),
      ...timetableRoutes(),
      ...staffRoutes(),
      ...registrarRoutes(),
      ...bursarRoutes(),
      ...tutorRoutes(),
      ...studentRoutes(),
    ],
  );
}
