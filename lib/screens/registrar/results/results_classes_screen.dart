part of 'results_screen.dart';

/// The classes of one intake: each track, year and semester its enrolled
/// students are in now, with the set that intake gave the track's series.
class ResultsClassesScreen extends StatelessWidget {
  final String title;
  final Intake? intake;
  final List<StudentRecord> students;

  const ResultsClassesScreen({
    super.key,
    required this.title,
    required this.intake,
    required this.students,
  });

  @override
  Widget build(BuildContext context) {
    final classes = <(ProgramType, int, int), int>{};
    for (final s in students) {
      final key = (s.programType, s.year, s.semester);
      classes[key] = (classes[key] ?? 0) + 1;
    }
    final keys = classes.keys.toList()
      ..sort((a, b) {
        final byTrack = a.$1.index.compareTo(b.$1.index);
        if (byTrack != 0) return byTrack;
        final byYear = a.$2.compareTo(b.$2);
        return byYear != 0 ? byYear : a.$3.compareTo(b.$3);
      });
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: keys.isEmpty
          ? const AppEmptyState(
              icon: Icons.groups,
              title: 'No classes',
              message: 'No enrolled students in this intake.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final key in keys)
                  Card(
                    child: ListTile(
                      title: Text(_title(key.$1)),
                      subtitle: Text(_subtitle(key, classes[key]!)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ResultsStudentsScreen(
                            programType: key.$1,
                            year: key.$2,
                            semester: key.$3,
                            students: [
                              for (final s in students)
                                if (s.programType == key.$1 &&
                                    s.year == key.$2 &&
                                    s.semester == key.$3)
                                  s,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  /// "Certificate · Nursing · Set 34", as in Academic Structure.
  String _title(ProgramType type) {
    final set = intake?.setFor(type);
    return [
      seriesOf(type).label,
      courseOf(type),
      if (set != null) 'Set ${setLabel(set)}',
    ].join(' · ');
  }

  String _subtitle((ProgramType, int, int) key, int count) {
    return [
      'Year ${key.$2} Semester ${key.$3}',
      '$count ${count == 1 ? 'student' : 'students'}',
    ].join(' · ');
  }
}
