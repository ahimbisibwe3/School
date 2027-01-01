part of 'registrar_routes.dart';

List<RouteBase> _registrarMoreRoutes() => [
  GoRoute(
    path: AppRoutes.registrarStudentHistory,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? StudentHistoryScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarDiscipline,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? DisciplineScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarPlaceStudents,
    builder: (_, __) => const BulkPlacementsScreen(),
  ),
  GoRoute(
    path: AppRoutes.registrarPlacements,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? PlacementsScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.signedDocuments,
    builder: (_, __) => const SignedDocumentsScreen(),
  ),
  GoRoute(
    path: AppRoutes.signedDocument,
    // The document's id travels as `extra`; without it, show the list.
    builder: (_, state) {
      final extra = state.extra;
      return extra is String
          ? SignedDocumentScreen(id: extra)
          : const SignedDocumentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarDocuments,
    builder: (_, state) {
      final extra = state.extra;
      return extra is StudentRecord
          ? ResultDocumentScreen(student: extra)
          : const AdminStudentsScreen();
    },
  ),
  GoRoute(
    path: AppRoutes.registrarStudentBio,
    // The student travels as `extra`; without it, show the list.
    builder: (_, state) {
      final extra = state.extra;
      return extra is ({String bioKey, String label})
          ? StudentBioScreen(bioKey: extra.bioKey, label: extra.label)
          : const AdminStudentsScreen();
    },
  ),
];
