import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/student_status.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import 'class_screen.dart';

/// The Registrar's overview of every class: found from the sets and students,
/// sorted three ways, searchable, each with whether its tutors are in order.
class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  late final _students = context.read<EnrolledStudentsProvider>().watch();
  late final _subjects = StructureRepository().watchAllSubjects();
  late final _assignments =
      TutorRepository().watchAllAssignments().asBroadcastStream();
  late final _tutors = TutorRepository().watchAllTutors().asBroadcastStream();

  ClassSort _sort = ClassSort.byDefault;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Academic Structure'),
      ),
      drawer: academicDrawer(context, current: 'structure'),
      body: StreamBuilder<List<StudentRecord>>(
        stream: _students,
        builder: (context, studentSnap) => StreamBuilder<List<Subject>>(
          stream: _subjects,
          builder: (context, subjectSnap) =>
              StreamBuilder<List<TutorAssignment>>(
            stream: _assignments,
            builder: (context, assignmentSnap) =>
                StreamBuilder<List<TutorAccount>>(
              stream: _tutors,
              builder: (context, tutorSnap) {
                final error = studentSnap.error ??
                    subjectSnap.error ??
                    assignmentSnap.error ??
                    tutorSnap.error;
                if (error != null) {
                  return AppErrorDisplay(
                    failure: UnknownFailure(error.toString()),
                  );
                }
                final students = studentSnap.data;
                final subjects = subjectSnap.data;
                final assignments = assignmentSnap.data;
                final tutors = tutorSnap.data;
                if (students == null ||
                    subjects == null ||
                    assignments == null ||
                    tutors == null) {
                  return const AppLoadingIndicator();
                }
                return _body(students, subjects, assignments, tutors);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    List<StudentRecord> records,
    List<Subject> subjects,
    List<TutorAssignment> assignments,
    List<TutorAccount> tutors,
  ) {
    final studying = [
      for (final r in records)
        if (r.isActive || r.status == StudentStatus.retake)
          (
            programType: r.programType,
            setNumber: r.setNumber,
            year: r.year,
            semester: r.semester,
          ),
    ];
    final classes = deriveClasses(studying);
    final retake = retakeSetsOf(studying);
    final tutorNames = {for (final t in tutors) t.id: t.name};

    List<Subject> subjectsOf(ClassGroup c) => [
          for (final s in subjects)
            if (s.programType == c.programType &&
                s.year == c.year &&
                s.semester == c.semester)
              s,
        ];

    int toFix(ClassGroup c) {
      var n = 0;
      for (final s in subjectsOf(c)) {
        final mine = [for (final a in assignments) if (a.subjectId == s.id) a];
        if (!checkSubject(topics: s.topics, assignments: mine).isComplete) n++;
      }
      return n;
    }

    bool matches(ClassGroup c) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      if ('${c.title} ${c.setTitle}'.toLowerCase().contains(q)) return true;
      for (final s in subjectsOf(c)) {
        if (s.name.toLowerCase().contains(q)) return true;
        for (final a in assignments) {
          if (a.subjectId == s.id &&
              (tutorNames[a.tutorId] ?? '').toLowerCase().contains(q)) {
            return true;
          }
        }
      }
      return false;
    }

    final shown = sortClasses([for (final c in classes) if (matches(c)) c], _sort);

    Widget row(ClassGroup c) {
      final count = subjectsOf(c).length;
      final fix = toFix(c);
      return ListTile(
        title: Text(
          _sort == ClassSort.bySet
              ? c.course
              : _sort == ClassSort.byCourse
                  ? 'Set ${setLabel(c.setNumber)} · Year ${c.year} Semester ${c.semester}'
                  : c.title,
        ),
        subtitle: Text(
          '${_sort == ClassSort.byDefault ? 'Year ${c.year} Semester ${c.semester} · ' : ''}'
          'Set ${setLabel(c.setNumber)} · '
          '$count subject${count == 1 ? '' : 's'} · '
          '${c.studentCount} student${c.studentCount == 1 ? '' : 's'}',
        ),
        trailing: _StatusChip(subjectCount: count, toFix: fix),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ClassScreen(group: c)),
        ),
      );
    }

    final children = <Widget>[];
    String? heading;
    for (final c in shown) {
      final next = switch (_sort) {
        ClassSort.byDefault => null,
        ClassSort.bySet => c.setTitle,
        ClassSort.byCourse => c.series.label,
      };
      if (next != null && next != heading) {
        heading = next;
        children.add(_Heading(next));
      }
      children.add(row(c));
    }
    if (children.isEmpty) {
      children.add(
        AppEmptyState(
          icon: Icons.account_tree_outlined,
          title: _query.isEmpty ? 'No classes yet' : 'Nothing found',
          message: _query.isEmpty
              ? 'Classes appear here once students are placed in a set.'
              : 'No class, subject or tutor matches "$_query".',
        ),
      );
    }
    if (retake.isNotEmpty && _query.isEmpty) {
      children.add(const _Heading('Retake sets'));
      for (final r in retake) {
        children.add(
          ListTile(
            title: Text('${r.series.label} · Set ${setLabel(r.setNumber)}'),
            subtitle: Text(
              '${r.studentCount} student${r.studentCount == 1 ? '' : 's'} · '
              'attend only the failed subject, with the juniors in the class '
              'that teaches it',
            ),
          ),
        );
      }
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search a class, subject or tutor',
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
        const SizedBox(height: 24),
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

/// Green when every subject has its tutors in order, amber with the count
/// still to fix.
class _StatusChip extends StatelessWidget {
  final int subjectCount;
  final int toFix;
  const _StatusChip({required this.subjectCount, required this.toFix});

  @override
  Widget build(BuildContext context) {
    final ok = subjectCount > 0 && toFix == 0;
    final color = ok ? Colors.green : Colors.amber;
    final text = subjectCount == 0
        ? 'No subjects'
        : ok
            ? 'Complete'
            : '$toFix to fix';
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: color.withValues(alpha: 0.2),
      side: BorderSide(color: color),
      label: Text(text),
    );
  }
}
