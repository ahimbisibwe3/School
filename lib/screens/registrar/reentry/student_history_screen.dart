import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/reentry.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'student_history_screen_more.dart';

/// One person's history across admission numbers: each record (old numbers lead
/// to the new one) and each move, oldest first. The transcript button opens
/// the printable transcript, which lists the same moves.
class StudentHistoryScreen extends StatefulWidget {
  final StudentRecord student;
  const StudentHistoryScreen({super.key, required this.student});

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  final _repository = StudentReentryRepository();
  late Future<(List<StudentRecord>, List<MovementEntry>)> _data = _load();

  Future<(List<StudentRecord>, List<MovementEntry>)> _load() async {
    final person = widget.student.personKey;
    final records = await _repository.recordsOf(person);
    final moves = await _repository.movementsOf(person);
    return (records, moves);
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    return Scaffold(
      appBar: AppBar(title: Text('History: ${student.name}')),
      body: FutureBuilder(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            return AppErrorDisplay(
              failure: error is AppFailure
                  ? error
                  : const UnknownFailure('Could not load the history.'),
              onRetry: () => setState(() => _data = _load()),
            );
          }
          final data = snapshot.data;
          if (data == null) return const AppLoadingIndicator();
          return _body(context, data.$1, data.$2);
        },
      ),
    );
  }

}
