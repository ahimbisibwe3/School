part of 'circular_dates_screen.dart';

class _Classes extends StatelessWidget {
  final String semester;
  final CircularRepository repository;

  const _Classes({super.key, required this.semester, required this.repository});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CircularClass>>(
      stream: repository.watchClasses(semester),
      builder: (context, classes) => StreamBuilder<Map<String, CircularDates>>(
        stream: repository.watchDates(semester),
        builder: (context, dates) {
          if (classes.hasError || dates.hasError) {
            return const Center(child: Text('Could not load the classes.'));
          }
          if (!classes.hasData || !dates.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (classes.data!.isEmpty) {
            return const Center(
              child: Text('This circular has no classes yet.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              for (final b in classes.data!)
                ClassDatesCard(
                  key: ValueKey('$semester/${b.classKey}'),
                  semester: semester,
                  block: b,
                  saved: dates.data![b.classKey],
                  repository: repository,
                ),
            ],
          );
        },
      ),
    );
  }
}
