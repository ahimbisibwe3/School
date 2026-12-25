import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/class_catalogue.dart';
import '../../data/models/student_record.dart';
import '../../data/models/student_status.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/structure_repository.dart';
import '../../providers/enrolled_students_provider.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';

/// The classes that exist now, found from the students and never picked: a
/// programme, a set and where that set is now, how many students and how many
/// units it has, in the same format as Academic Structure. The same list serves every screen that works on one
/// class; [onOpen] says what a tap does. The students come from the shared
/// [EnrolledStudentsProvider], so opening this loads nobody again.
class ClassListScreen extends StatefulWidget {
  final String title;
  final void Function(BuildContext context, ClassGroup group) onOpen;

  /// A drawer, for a screen that is a section of its own (Teaching progress).
  final Widget? drawer;

  /// Buttons in the app bar.
  final List<Widget>? actions;

  const ClassListScreen({
    super.key,
    required this.title,
    required this.onOpen,
    this.drawer,
    this.actions,
  });

  @override
  State<ClassListScreen> createState() => _ClassListScreenState();
}

class _ClassListScreenState extends State<ClassListScreen> {
  late final _students = context.read<EnrolledStudentsProvider>().watch();
  late final _subjects = StructureRepository().watchAllSubjects();
  String _query = '';
  ClassSort _sort = ClassSort.byDefault;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      drawer: widget.drawer,
      body: StreamBuilder<List<StudentRecord>>(
        stream: _students,
        builder: (context, studentSnap) => StreamBuilder<List<Subject>>(
          stream: _subjects,
          builder: (context, subjectSnap) {
            final error = studentSnap.error ?? subjectSnap.error;
            if (error != null) {
              return AppErrorDisplay(failure: UnknownFailure(error.toString()));
            }
            final students = studentSnap.data;
            final subjects = subjectSnap.data;
            if (students == null || subjects == null) {
              return const AppLoadingIndicator();
            }
            return _body(students, subjects);
          },
        ),
      ),
    );
  }

  Widget _body(List<StudentRecord> students, List<Subject> subjects) {
    final studying = [
      for (final r in students)
        if (r.isActive || r.status == StudentStatus.retake)
          (
            programType: r.programType,
            setNumber: r.setNumber,
            year: r.year,
            semester: r.semester,
          ),
    ];
    final classes = deriveClasses(studying);

    List<Subject> unitsOf(ClassGroup c) => [
          for (final s in subjects)
            if (s.programType == c.programType &&
                s.year == c.year &&
                s.semester == c.semester)
              s,
        ];

    bool matches(ClassGroup c) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      if ('${c.title} ${c.setTitle}'.toLowerCase().contains(q)) return true;
      return unitsOf(c).any((s) => s.name.toLowerCase().contains(q));
    }

    final shown = sortClasses([for (final c in classes) if (matches(c)) c], _sort);
    final children = <Widget>[];
    String? heading;
    for (final c in shown) {
      final next = c.headingFor(_sort);
      if (next != null && next != heading) {
        heading = next;
        children.add(_Heading(next));
      }
      final units = unitsOf(c).length;
      children.add(
        ListTile(
          title: Text(c.rowTitle(_sort)),
          subtitle: Text(c.rowSubtitle(_sort, units)),
          trailing: _UnitsChip(units),
          onTap: () => widget.onOpen(context, c),
        ),
      );
    }
    if (children.isEmpty) {
      children.add(
        AppEmptyState(
          icon: Icons.groups_outlined,
          title: _query.isEmpty ? 'No classes yet' : 'Nothing found',
          message: _query.isEmpty
              ? 'Classes appear here once students are placed in a set.'
              : 'No class or unit matches "$_query".',
        ),
      );
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
              hintText: 'Search a class or unit',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<ClassSort>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ClassSort.byDefault, label: Text('Default')),
              ButtonSegment(value: ClassSort.bySet, label: Text('By set')),
              ButtonSegment(value: ClassSort.byCourse, label: Text('By course')),
            ],
            selected: {_sort},
            onSelectionChanged: (s) => setState(() => _sort = s.first),
          ),
        ),
        ...children,
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

/// Green with the number of units; amber when the class has none yet.
class _UnitsChip extends StatelessWidget {
  final int units;
  const _UnitsChip(this.units);

  @override
  Widget build(BuildContext context) {
    final color = units > 0 ? Colors.green : Colors.amber;
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: color.withValues(alpha: 0.2),
      side: BorderSide(color: color),
      label: Text(units == 0 ? 'No units' : '$units unit${units == 1 ? '' : 's'}'),
    );
  }
}

/// Opens the class list so that tapping a class returns it, for a screen that
/// filters by class. Null when the person goes back without choosing.
Future<ClassGroup?> pickClass(
  BuildContext context, {
  String title = 'Choose a class',
}) =>
    Navigator.of(context).push<ClassGroup>(
      MaterialPageRoute<ClassGroup>(
        builder: (_) => ClassListScreen(
          title: title,
          onOpen: (context, group) => Navigator.of(context).pop(group),
        ),
      ),
    );
