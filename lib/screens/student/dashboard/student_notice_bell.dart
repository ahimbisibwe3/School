import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/utils/save_file.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/student_record.dart';
import '../../../data/services/student_account_api.dart';
import '../../../data/services/student_topics.dart';

part 'student_notice_bell_is_upcoming.dart';

/// The student's notice bell, with a count of unseen notices.
class StudentNoticeBell extends StatefulWidget {
  final StudentRecord student;
  const StudentNoticeBell({super.key, required this.student});

  @override
  State<StudentNoticeBell> createState() => _StudentNoticeBellState();
}

class _StudentNoticeBellState extends State<StudentNoticeBell>
    with WidgetsBindingObserver {
  final _api = StudentAccountApi();
  List<Map<String, dynamic>> _notices = const [];
  Set<String> _seen = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final p = widget.student.programType.name;
    final y = widget.student.year;
    final set = widget.student.setNumber;
    unawaited(StudentTopics.follow([
      'all',
      'p_$p',
      'y_$y',
      'p_${p}_y_$y',
      // A notice to one set or to this student alone; the Worker's key for a
      // set writes the point of x.5 as a dash.
      if (set != null)
        'p_${p}_set_${(set == set.truncate() ? '${set.truncate()}' : '$set').replaceFirst('.', '-')}',
      's_${widget.student.id}',
    ]));
    unawaited(_load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notices.where((n) => !_seen.contains('${n['id']}')).length;
    return IconButton(
      tooltip: 'Notices',
      onPressed: _open,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const AppIcon(AppIcons.bell),
      ),
    );
  }
}
