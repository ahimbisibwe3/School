import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/class_catalogue.dart' show courseOf, seriesOf, setLabel;
import '../../../data/models/coursework.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/coursework_repository.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../classwork/subject_classwork_screen.dart';
import '../coursework/coursework_screen.dart';
import '../uhpab/uhpab_sittings_screen.dart';

part 'results_classes_screen.dart';
part 'results_students_screen.dart';
part 'results_student_screen.dart';
part 'results_students_screen_open.dart';
part 'results_students_screen_tile.dart';

/// Results: every intake, then its classes, then its students. Fetched from
/// the intakes and student records, so nothing is typed here.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late final _intakes = IntakeRepository().watchAll();
  late final _students = StudentRepository().watchAllStudents();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => context.push(AppRoutes.registrarPublishResults),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'publish',
                child: Text('Publish UHPAB results'),
              ),
            ],
          ),
        ],
      ),
      drawer: appDrawer(context, current: 'results'),
      body: StreamBuilder<List<Intake>>(
        stream: _intakes,
        builder: (context, intakeSnap) => StreamBuilder<List<StudentRecord>>(
          stream: _students,
          builder: (context, studentSnap) {
            if (intakeSnap.hasError || studentSnap.hasError) {
              return const AppErrorDisplay(
                failure: UnknownFailure('Could not load the results.'),
              );
            }
            final intakes = intakeSnap.data;
            final students = studentSnap.data;
            if (intakes == null || students == null) {
              return const AppLoadingIndicator();
            }
            final enrolled = [
              for (final s in students)
                if (s.isEnrolled) s,
            ];
            final known = {for (final i in intakes) i.id};
            final earlier = [
              for (final s in enrolled)
                if (s.intake == null || !known.contains(s.intake)) s,
            ];
            if (intakes.isEmpty && earlier.isEmpty) {
              return const AppEmptyState(
                icon: Icons.fact_check,
                title: 'No classes yet',
                message: 'Open an intake and admit students to see classes.',
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final intake in intakes)
                  _intakeCard(
                    title: intake.label,
                    subtitle: _setsText(intake),
                    students: [
                      for (final s in enrolled)
                        if (s.intake == intake.id) s,
                    ],
                    intake: intake,
                  ),
                if (earlier.isNotEmpty)
                  _intakeCard(
                    title: 'Earlier students',
                    subtitle: 'Admitted before intakes were recorded',
                    students: earlier,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _setsText(Intake intake) {
    if (intake.sets.isEmpty) return 'No sets typed yet';
    return [
      for (final series in SetSeries.values)
        if (intake.sets[series] != null)
          '${series.label}: set ${Intake.formatSet(intake.sets[series]!)}',
    ].join(' · ');
  }

  Widget _intakeCard({
    required String title,
    required String subtitle,
    required List<StudentRecord> students,
    Intake? intake,
  }) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text('$subtitle\n${students.length} enrolled'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultsClassesScreen(
              title: title,
              intake: intake,
              students: students,
            ),
          ),
        ),
      ),
    );
  }
}
