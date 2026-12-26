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

  bool _inScope(StudentRecord s) {
    final g = widget.group;
    return g == null ||
        (s.programType == g.programType &&
            s.setNumber == g.setNumber &&
            s.year == g.year &&
            s.semester == g.semester);
  }

  int _rank(FeeStatus? s) => switch (s) {
        FeeStatus.cleared => 0,
        FeeStatus.partlyPaid => 1,
        FeeStatus.notPaid => 2,
        null => 3,
      };

  /// The students in scope, narrowed and sorted as chosen.
  List<StudentEntry> _shown(
    List<StudentRecord> students,
    Map<String, FeeSummary> tuition,
  ) {
    final entries = StudentEntry.build(
      students: [for (final s in students) if (_inScope(s)) s],
      fees: const [],
      contacts: const {},
      feeStatuses: tuition,
    ).where((e) => e.student != null && e.student!.isEnrolled).toList();
    final narrowed = _only == null
        ? entries
        : entries.where((e) => e.currentFeeStatus == _only).toList();
    int byName(StudentEntry a, StudentEntry b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    narrowed.sort((a, b) {
      switch (_sort) {
        case _Sort.name:
          return byName(a, b);
        case _Sort.tuition:
          final r = _rank(a.currentFeeStatus).compareTo(_rank(b.currentFeeStatus));
          return r != 0 ? r : byName(a, b);
        case _Sort.performance:
          final ma = _marks?[a.admissionNumber];
          final mb = _marks?[b.admissionNumber];
          if (ma == null && mb == null) return byName(a, b);
          if (ma == null) return 1;
          if (mb == null) return -1;
          final r = mb.compareTo(ma);
          return r != 0 ? r : byName(a, b);
      }
    });
    return narrowed;
  }

  /// Performance is the average of a student's coursework totals over the
  /// units of the class; loaded the first time it is asked for.
  Future<void> _loadMarks() async {
    final g = widget.group;
    if (g == null || _marks != null || _marksLoading) return;
    setState(() => _marksLoading = true);
    try {
      final subjects = await StructureRepository().watchAllSubjects().first;
      final totals = <String, List<double>>{};
      for (final subject in subjects) {
        if (subject.programType != g.programType ||
            subject.year != g.year ||
            subject.semester != g.semester) {
          continue;
        }
        for (final e in await CourseworkRepository().forSubject(subject.id)) {
          if (e.marks.isComplete) {
            totals.putIfAbsent(e.admissionNumber, () => []).add(e.marks.total);
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _marks = {
          for (final e in totals.entries)
            e.key: e.value.reduce((a, b) => a + b) / e.value.length,
        };
        _marksLoading = false;
      });
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _marks = const {};
        _marksLoading = false;
        _sort = _Sort.name;
      });
      _tell(e.message);
    }
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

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

  /// The marked students that are still on the screen.
  List<StudentEntry> _chosen(List<StudentEntry> shown) =>
      [for (final e in shown) if (_selected.contains(e.student!.id)) e];

  List<StudentEntry> _lastShown = const [];

  Widget _body(List<StudentEntry> shown) {
    _lastShown = shown;
    final chosen = _chosen(shown).length;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<_Sort>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(value: _Sort.name, label: Text('A to Z')),
              const ButtonSegment(value: _Sort.tuition, label: Text('Tuition')),
              ButtonSegment(
                value: _Sort.performance,
                label: const Text('Marks'),
                enabled: widget.group != null,
              ),
            ],
            selected: {_sort},
            onSelectionChanged: (s) {
              setState(() => _sort = s.first);
              if (s.first == _Sort.performance) _loadMarks();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _only == null,
                onSelected: (_) => setState(() => _only = null),
              ),
              for (final status in FeeStatus.values.reversed)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _only == status,
                  onSelected: (_) => setState(() => _only = status),
                ),
            ],
          ),
        ),
        if (_marksLoading) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(
            children: [
              Expanded(child: Text('$chosen of ${shown.length} marked')),
              TextButton(
                onPressed: shown.isEmpty
                    ? null
                    : () => setState(() {
                          _selected.addAll([for (final e in shown) e.student!.id]);
                        }),
                child: const Text('Mark all'),
              ),
              TextButton(
                onPressed: chosen == 0
                    ? null
                    : () => setState(() {
                          _selected.removeAll([for (final e in shown) e.student!.id]);
                        }),
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        if (shown.isEmpty)
          const AppEmptyState(
            icon: Icons.groups_outlined,
            title: 'No students here',
            message: 'No student matches. Try another tuition status.',
          ),
        for (final e in shown) _row(e),
        const SizedBox(height: 88),
      ],
    );
  }

  Widget _row(StudentEntry e) {
    final s = e.student!;
    final mark = _marks?[e.admissionNumber];
    final status = e.currentFeeStatus?.label ?? 'No fee record';
    return CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      value: _selected.contains(s.id),
      onChanged: _busy
          ? null
          : (v) => setState(() {
                v == true ? _selected.add(s.id) : _selected.remove(s.id);
              }),
      title: Text(e.name),
      subtitle: Text(
        '${e.admissionNumber} · $status'
        '${widget.group == null ? ' · ${courseOf(s.programType)} Y${s.year} S${s.semester}' : ''}'
        '${_sort == _Sort.performance ? (mark == null ? ' · no marks yet' : ' · ${mark.toStringAsFixed(1)}') : ''}',
      ),
    );
  }

  Widget? _bottomBar() {
    final chosen = _chosen(_lastShown).length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: _busy
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(value: _total == 0 ? null : _done / _total),
                  const SizedBox(height: 8),
                  Text('Placing students: $_done of $_total'),
                ],
              )
            : FilledButton.icon(
                onPressed: chosen == 0 ? null : _place,
                icon: const Icon(Icons.local_hospital_outlined),
                label: Text(chosen == 0
                    ? 'Mark students to place'
                    : 'Place $chosen student${chosen == 1 ? '' : 's'}'),
              ),
      ),
    );
  }
}

String _newRequestId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random.secure();
  return List.generate(24, (_) => chars[random.nextInt(chars.length)]).join();
}
