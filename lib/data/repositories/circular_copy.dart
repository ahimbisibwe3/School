part of 'circular_repository.dart';

extension CircularCopy on CircularRepository {
  Future<void> _copyFromSemester(
    String from,
    String to, {
    String? title,
    Set<String>? classKeys,
    CircularScope? scope,
    String? target,
  }) async {
    await CircularRepository._gate.hold(
      PendingType.circularCopy,
      target: to,
      summary: 'Start circular $to from $from',
      payload: () => {
        'from': from,
        'to': to,
        'title': title,
        'classKeys': classKeys?.toList(),
        'scope': scope?.key,
        'target': target,
      },
    );
    await _run(() async {
        if (!Circular.isCircularId(to) || from == to) {
          throw const CircularFailure('This is not a new circular id.');
        }
        final source = await _circular(from).get();
        if (!source.exists) {
          throw const CircularFailure('There is no circular to copy from.');
        }
        if ((await _circular(to).get()).exists) {
          throw CircularFailure('A circular for $to already exists.');
        }
        final blocks = [
          for (final c in await _loadClasses(from))
            if (classKeys == null || classKeys.contains(c.classKey)) c,
        ];
        // The parent goes first: the rules let a class block in only while the
        // circular exists as a draft.
        await saveDraft(_parse(source).copyAsDraft(
          to,
          title: title,
          scope: scope,
          target: target,
        ));
        final batch = _firestore.batch();
        for (final c in blocks) {
          batch.set(
            _circular(to).collection('classes').doc(c.classKey),
            {...c.toMap(), ..._stamp()},
          );
        }
        await batch.commit();
      });
  }

  Future<void> _copyClass(
    String semester,
    String fromKey,
    String toKey,
  ) async {
    await CircularRepository._gate.hold(
      PendingType.circularCopyClass,
      target: '$semester/$toKey',
      summary: 'Circular $semester: copy $fromKey to $toKey',
      payload: () => {'semester': semester, 'from': fromKey, 'to': toKey},
    );
    await _run(() async {
        final target = CircularClass.parseKey(toKey);
        if (target == null) throw const CircularFailure('Not a class.');
        final classes = _circular(semester).collection('classes');
        final source = await classes.doc(fromKey).get();
        if (!source.exists) {
          throw const CircularFailure('There is no class to copy from.');
        }
        if ((await classes.doc(toKey).get()).exists) {
          throw const CircularFailure(
            'That class already has a block. Delete it first, or edit it.',
          );
        }
        final copy = CircularClass.fromMap(source.data()!)
            .copiedTo(target.type, target.year, target.semester);
        await saveClass(semester, copy);
      });
  }
}
