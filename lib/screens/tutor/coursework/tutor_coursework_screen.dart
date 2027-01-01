import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_sheet.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import 'tutor_marks_screen.dart';

/// The classes a tutor marks: one row per assigned subject and set. The
/// sheets are built by the Registrar's app from the students and the
/// subjects, so nothing is picked here.
class TutorCourseworkScreen extends StatefulWidget {
  const TutorCourseworkScreen({super.key});

  @override
  State<TutorCourseworkScreen> createState() => _TutorCourseworkScreenState();
}

class _TutorCourseworkScreenState extends State<TutorCourseworkScreen> {
  late Future<List<(CourseworkSheet, MarkProgress)>> _sheets = _load();

  Future<List<(CourseworkSheet, MarkProgress)>> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const [];
    final assignments =
        await TutorRepository().watchAssignmentsForTutor(uid).first;
    final repo = CourseworkSheetRepository();
    final sheets =
        await repo.sheetsForSubjects({for (final a in assignments) a.subjectId});
    return [
      for (final sheet in sheets)
        (sheet, MarkProgress.of(sheet, await repo.marksOnce(sheet))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coursework marks')),
      body: FutureBuilder<List<(CourseworkSheet, MarkProgress)>>(
        future: _sheets,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load your classes.'));
          }
          final sheets = snap.data;
          if (sheets == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (sheets.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No class is ready for marking yet. A class '
                    'appears once you are assigned a subject and the Registrar '
                    'has students in it.'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => setState(() => _sheets = _load()),
            child: ListView.separated(
              itemCount: sheets.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final (sheet, progress) = sheets[i];
                return ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(sheet.title),
                  subtitle: Text('Year ${sheet.year} Semester '
                      '${sheet.semester} · ${progress.line}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TutorMarksScreen(sheet: sheet),
                      ),
                    );
                    if (mounted) setState(() => _sheets = _load());
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
