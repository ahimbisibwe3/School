import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/reentry.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';

part 'reentry_list_screen_load.dart';

/// Students waiting to be re-entered: pushed back (after publishing) or on
/// leave. A pushed-back student can join only once the junior set exists, so
/// the others sit here as pending until the Registrar types that set.
class ReentryListScreen extends StatefulWidget {
  const ReentryListScreen({super.key});

  @override
  State<ReentryListScreen> createState() => _ReentryListScreenState();
}

class _ReentryListScreenState extends State<ReentryListScreen> {
  final _repository = StudentReentryRepository();
  StreamSubscription<List<Intake>>? _intakeSubscription;
  List<StudentRecord>? _students;
  List<Intake>? _intakes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Intakes are few and may change while the list is open; the students
    // waiting are read once, and again on a pull or after a re-entry.
    _intakeSubscription = IntakeRepository().watchAll().listen(
      (v) {
        if (mounted) setState(() => _intakes = v);
      },
      onError: (_) {
        if (mounted) setState(() => _failed = true);
      },
    );
    _load();
  }

  @override
  void dispose() {
    _intakeSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final students = _students;
    final intakes = _intakes;
    return Scaffold(
      appBar: AppBar(title: const Text('Re-entry')),
      drawer: appDrawer(context, current: 'reentry'),
      body: _failed
          ? const AppErrorDisplay(
              failure: UnknownFailure('Could not load the students.'),
            )
          : students == null || intakes == null
              ? const AppLoadingIndicator()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _list(students, intakes),
                ),
    );
  }
}
