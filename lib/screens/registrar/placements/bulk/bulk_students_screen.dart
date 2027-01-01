import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/class_catalogue.dart';
import '../../../../data/models/student_entry.dart';
import '../../../../data/models/student_fee.dart';
import '../../../../data/models/student_record.dart';
import '../../../../data/repositories/coursework_repository.dart';
import '../../../../data/repositories/fee_repository.dart';
import '../../../../data/repositories/structure_repository.dart';
import '../../../../data/services/notification_api.dart';
import '../../../../providers/enrolled_students_provider.dart';
import '../../../../widgets/common/app_empty_state.dart';
import '../../../../widgets/common/app_error_display.dart';
import '../../../../widgets/common/app_loading_indicator.dart';
import 'bulk_placement_dialog.dart';

part 'bulk_students_screen_run.dart';
part 'bulk_students_screen_in_scope.dart';
part 'bulk_students_screen_load_marks.dart';
part 'bulk_students_screen_body.dart';
part 'bulk_students_screen_row.dart';

enum _Sort { name, tuition, performance }

/// The students of one class or set (or, with no [group], everyone studying)
/// to mark and place. Sort by name, tuition status or performance; narrow by
/// tuition status; mark; then send them to a placement.
class BulkStudentsScreen extends StatefulWidget {
  final ClassGroup? group;

  const BulkStudentsScreen({super.key, this.group});

  @override
  State<BulkStudentsScreen> createState() => _BulkStudentsScreenState();
}

class _BulkStudentsScreenState extends State<BulkStudentsScreen> {
  late final _students = context.read<EnrolledStudentsProvider>().watch();
  late final _tuition = FeeRepository().watchStatusSummaries();
  final _selected = <String>{};
  _Sort _sort = _Sort.name;
  FeeStatus? _only;

  /// Average coursework total per admission number, loaded when asked for.
  Map<String, double>? _marks;
  bool _marksLoading = false;

  /// How far a placing run has got, and whether one is running.
  bool _busy = false;
  int _done = 0;
  int _total = 0;

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      appBar: AppBar(
        title: Text(g == null ? 'By tuition status' : '${g.course} · ${g.setTitle}'),
      ),
      body: StreamBuilder<List<StudentRecord>>(
        stream: _students,
        builder: (context, studentSnap) => StreamBuilder<Map<String, FeeSummary>>(
          stream: _tuition,
          builder: (context, tuitionSnap) {
            final error = studentSnap.error ?? tuitionSnap.error;
            if (error != null) {
              return AppErrorDisplay(failure: UnknownFailure(error.toString()));
            }
            final students = studentSnap.data;
            final tuition = tuitionSnap.data;
            if (students == null || tuition == null) {
              return const AppLoadingIndicator();
            }
            return _body(_shown(students, tuition));
          },
        ),
      ),
      bottomNavigationBar: _bottomBar(),
    );
  }

  List<StudentEntry> _lastShown = const [];
}

String _newRequestId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random.secure();
  return List.generate(24, (_) => chars[random.nextInt(chars.length)]).join();
}
