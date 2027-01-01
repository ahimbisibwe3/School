part of 'reentry_sheet_screen.dart';

/// The re-entry sheet: a held student gets a new record and admission number.
/// For a pushback the reason is pre-filled from what publishing logged, the
/// set is the next junior one (15 becomes 15.5) and the intake is the one with
/// the junior set. The Registrar types or confirms the intake, set, class and
/// number. Fees, coursework, attendance, discipline and placements start
/// fresh; exam attempts carry over.
class ReentrySheetScreen extends StatefulWidget {
  final StudentRecord student;
  const ReentrySheetScreen({super.key, required this.student});

  @override
  State<ReentrySheetScreen> createState() => _ReentrySheetScreenState();
}
