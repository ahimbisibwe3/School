part of 'circular_repository.dart';

/// The writes. Each asks the gate first: an assistant's change is queued for
/// the senior while Auto-verify is off, and the senior's approval runs the
/// same method again as the senior.
extension CircularWrite on CircularRepository {
  Future<void> _saveDraft(Circular circular) async {
    _check(circular.problems);
    if (!circular.isDraft) {
      throw const CircularFailure('A published circular cannot be changed.');
    }
    await CircularRepository._gate.hold(
      PendingType.circularDraft,
      target: circular.semester,
      summary: 'Circular ${circular.semester}: ${circular.title}',
      payload: circular.toMap,
    );
    await _run(
      () => _circular(circular.semester).set({...circular.toMap(), ..._stamp()}),
    );
  }

  Future<void> _saveClass(String semester, CircularClass block) async {
    _check(block.problems);
    await CircularRepository._gate.hold(
      PendingType.circularClass,
      target: '$semester/${block.classKey}',
      summary: 'Circular $semester: fees for ${block.classKey}',
      payload: () => {'semester': semester, ...block.toMap()},
    );
    await _run(
      () => _circular(semester)
          .collection('classes')
          .doc(block.classKey)
          .set({...block.toMap(), ..._stamp()}),
    );
  }

  Future<void> _deleteClass(String semester, String classKey) async {
    await CircularRepository._gate.hold(
      PendingType.circularClassDelete,
      target: '$semester/$classKey',
      summary: 'Circular $semester: remove $classKey',
      payload: () => {'semester': semester, 'classKey': classKey},
    );
    await _run(
      () => _circular(semester).collection('classes').doc(classKey).delete(),
    );
  }

  Future<void> _saveDates(
    String semester,
    String classKey,
    CircularDates dates,
  ) async {
    _check(dates.problems);
    await CircularRepository._gate.hold(
      PendingType.circularDates,
      target: '$semester/$classKey',
      summary: 'Circular $semester: dates for $classKey',
      payload: () => {
        'semester': semester,
        'classKey': classKey,
        ...dates.toMap(),
      },
    );
    await _run(
      () => _circular(semester)
          .collection('dates')
          .doc(classKey)
          .set({...dates.toMap(), ..._stamp()}),
    );
  }

  Future<void> _saveBalancesGated(List<CarriedBalance> balances) async {
    for (final b in balances) {
      _check(b.problems);
    }
    if (balances.isEmpty) return;
    final semester = balances.first.semester;
    await CircularRepository._gate.hold(
      PendingType.circularBalances,
      target: semester,
      summary: '${balances.length} balance(s) from before, circular $semester',
      payload: () => {'balances': [for (final b in balances) b.toMap()]},
    );
    await _saveBalances(balances);
  }
}
