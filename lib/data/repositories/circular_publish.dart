part of 'circular_repository.dart';

extension CircularPublish on CircularRepository {
  /// Order: check every class, set each class's tuition (the class amount and
  /// every student in it), then mark the circular published. If a class fails
  /// part way the circular stays a draft; publishing again repeats the same
  /// totals, so it is safe to retry. `paid` is never touched.
  Future<void> _publish(String semester) async {
    await CircularRepository._gate.hold(
      PendingType.circularPublish,
      target: semester,
      summary: 'Publish the $semester circular',
      payload: () => {'semester': semester},
    );
    await _run(() async {
        final parent = await _circular(semester).get();
        if (!parent.exists) {
          throw const CircularFailure('There is no circular to publish.');
        }
        final classes = await _loadClasses(semester);
        final problems = circularPublishProblems(_parse(parent), classes);
        if (problems.isNotEmpty) throw CircularFailure(problems.join('\n'));

        final done = <String>[];
        try {
          for (final c in classes) {
            await _fees.saveClassTuition(
              c.programType,
              c.year,
              c.semester,
              c.total,
              lines: c.lines,
              requirements: c.requirements,
            );
            final records =
                await _fees.classRecords(c.programType, c.year, c.semester);
            await _fees.setClassTuition(records, c.total);
            done.add(c.label);
          }
        } on AppFailure catch (e) {
          throw CircularFailure(
            'Not published. ${done.isEmpty ? 'No class was changed' : 'Tuition '
                'was already set for: ${done.join(', ')}'}. The circular is '
                'still a draft; fix the problem and publish again. '
                '${e.message}',
          );
        }
        await _circular(semester).update({
          'status': 'published',
          'publishedAt': FieldValue.serverTimestamp(),
          ..._stamp(),
        });
      });
  }
}
