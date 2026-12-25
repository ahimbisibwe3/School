import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_sheet.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';

/// Where the tutors have got to: every class and subject with how many
/// students' marks are sent, waiting on the tutor, sent back or taken. The
/// classes still waiting on a tutor come first.
class CourseworkStatusScreen extends StatefulWidget {
  const CourseworkStatusScreen({super.key});

  @override
  State<CourseworkStatusScreen> createState() => _CourseworkStatusScreenState();
}

class _CourseworkStatusScreenState extends State<CourseworkStatusScreen> {
  late Future<List<(CourseworkSheet, MarkProgress)>> _data = _load();

  Future<List<(CourseworkSheet, MarkProgress)>> _load() async {
    final repo = CourseworkSheetRepository();
    final sheets = await repo.allSheets();
    final marks = await repo.allMarksBySheet();
    final rows = [
      for (final s in sheets) (s, MarkProgress.of(s, marks[s.id] ?? const {})),
    ];
    rows.sort((a, b) {
      final waiting = (a.$2.tutorDone ? 1 : 0) - (b.$2.tutorDone ? 1 : 0);
      return waiting != 0 ? waiting : a.$1.title.compareTo(b.$1.title);
    });
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Marks from tutors')),
      body: FutureBuilder<List<(CourseworkSheet, MarkProgress)>>(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load. Try again.'));
          }
          final rows = snap.data;
          if (rows == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (rows.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No sheets yet. They are built when a subject has '
                    'a tutor and students, each time Coursework is opened.'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => setState(() => _data = _load()),
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final (sheet, p) = rows[i];
                return ListTile(
                  leading: Icon(
                    p.tutorDone ? Icons.check_circle_outline : Icons.pending_outlined,
                    color: p.tutorDone ? null : Theme.of(context).colorScheme.error,
                  ),
                  title: Text(sheet.title),
                  subtitle: Text('Year ${sheet.year} Semester ${sheet.semester}'
                      ' · ${p.line}'),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
