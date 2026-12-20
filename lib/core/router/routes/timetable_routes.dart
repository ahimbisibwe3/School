import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app_routes.dart';
import '../../../providers/auth_provider.dart';
import '../../../screens/registrar/timetables/timetable_editor_screen.dart';
import '../../../screens/registrar/timetables/timetable_list_screen.dart';
import '../../../screens/registrar/timetables/timetable_viewer_screen.dart';

List<RouteBase> timetableRoutes() => [
  // Timetables and calendars
  GoRoute(
    path: AppRoutes.registrarTimetables,
    builder: (context, __) => TimetableListScreen(
      mode: context.read<AuthProvider>().hasRegistrarDuty
          ? TimetableListMode.registrar
          : TimetableListMode.principal,
    ),
  ),
  GoRoute(
    path: AppRoutes.registrarTimetableEditPattern,
    builder: (_, state) =>
        TimetableEditorScreen(timetableId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.timetableViewPattern,
    builder: (_, state) =>
        TimetableViewerScreen(timetableId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: AppRoutes.studentTimetables,
    builder: (_, __) => const TimetableListScreen(mode: TimetableListMode.student),
  ),
  GoRoute(
    path: AppRoutes.tutorTimetables,
    builder: (_, __) => const TimetableListScreen(mode: TimetableListMode.staff),
  ),
    ];
