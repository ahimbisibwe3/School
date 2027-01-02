part of 'timetable_repository.dart';

extension TimetableRepositorySave on TimetableRepository {
  Future<void> save(Timetable timetable) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid();
    await const VerificationGate().hold(
      PendingType.timetableSave,
      target: timetable.id,
      summary: 'Edit the timetable "${timetable.title}"',
      payload: () => {
        'id': timetable.id,
        // Refused on approval if someone saved a newer version meanwhile.
        'basedOn': timetable.updatedAt?.millisecondsSinceEpoch,
        'timetable': timetable.toCreateMap(),
      },
    );
    try {
      await _col.doc(timetable.id).update({
        ...timetable.toUpdateMap(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
      unawaited(ReminderRefresh.announce());
    } catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> setStatus(String id, TimetableStatus status) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid();
    await const VerificationGate().holdLazy(
      PendingType.timetableStatus,
      target: id,
      summary: () async =>
          '${status == TimetableStatus.published ? 'Publish' : 'Unpublish'} '
          'the timetable '
          '"${await recordLabel('timetables/$id', field: 'title')}"',
      payload: () => {'id': id, 'status': status.name},
    );
    try {
      await _col.doc(id).update({
        'status': status.name,
        if (status == TimetableStatus.published)
          'publishedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
      unawaited(ReminderRefresh.announce());
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// Moves the timetable to Trash (Registrar).
  Future<void> delete(String id) async {
    try {
      await TrashRepository(firestore: _firestore, auth: _auth)
          .moveToTrash(kind: TrashKind.timetable, id: id);
      unawaited(ReminderRefresh.announce());
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw _mapError(e);
    }
  }

  AppFailure _mapError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const UnauthorizedActionFailure(
        'You do not have permission to change timetables.',
      );
    }
    if (e is AppFailure) return e;
    return const UnknownFailure('Something went wrong. Please try again.');
  }
}
