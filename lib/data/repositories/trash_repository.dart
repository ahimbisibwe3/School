import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../models/semester_end.dart';
import '../models/trash_item.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'trash_repository_trash.dart';
part 'trash_repository_restore_failure.dart';

/// `trash` and `settings/semester`. Reading, restoring and emptying are the
/// Registrar's alone (rules); moving something in is also an assistant's,
/// which waits for the Registrar while his Auto-verify is off. The Worker
/// empties Trash after the semester end date.
class TrashRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TrashRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// A batch holds at most 500 writes; stay well under.
  static const int _chunk = 400;

  /// A document's name or title, else [id].
  static String labelOf(Map<String, dynamic> data, String id) {
    for (final key in ['name', 'title']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return id;
  }

  /// Moves one document to Trash. Nothing happens if it is already gone. The
  /// label defaults to the document's name or title, then its id.
  Future<void> moveToTrash({
    required TrashKind kind,
    required String id,
    String? label,
  }) async {
    final original = _firestore.collection(kind.collection).doc(id);
    final type = switch (kind) {
      TrashKind.subject => PendingType.subjectDelete,
      TrashKind.timetable => PendingType.timetableDelete,
      TrashKind.tutorAssignment => PendingType.assignmentRemove,
      // A report is ignored through the inbox, which holds it itself.
      TrashKind.disciplineReport => null,
    };
    if (type != null) {
      await ConnectivityGuard.requireOnline();
      await _gate.holdLazy(
        type,
        target: original.path,
        summary: () async {
          String name = label ?? id;
          if (label == null) {
            try {
              final data = (await original.get()).data();
              if (data != null) name = labelOf(data, id);
            } on FirebaseException {
              // The id will do.
            }
          }
          return '${type.label}: "$name" (moves to Trash)';
        },
        payload: () => {'id': id},
      );
    }
    await _run(() async {
      final found = await original.get();
      final data = found.data();
      if (!found.exists || data == null) return;
      final batch = _firestore.batch();
      stage(
        batch,
        kind: kind,
        original: original,
        data: data,
        label: label ?? labelOf(data, id),
      );
      await batch.commit();
    }, 'Could not delete. Check your connection and permissions.');
  }

  /// Restores each item on its own, so one that cannot be restored does not
  /// stop the others. Returns the labels of those that failed.
  Future<({int restored, List<String> failed})> restoreAll(
    Iterable<TrashItem> items,
  ) async {
    var restored = 0;
    final failed = <String>[];
    for (final item in items) {
      try {
        await restore(item);
        restored++;
      } on AppFailure {
        failed.add(item.label);
      }
    }
    return (restored: restored, failed: failed);
  }

  /// Deletes [items] for good.
  Future<void> empty(Iterable<TrashItem> items) async {
    final list = items.toList();
    await _run(() async {
      for (var i = 0; i < list.length; i += _chunk) {
        final batch = _firestore.batch();
        for (final item in list.skip(i).take(_chunk)) {
          batch.delete(_trash.doc(item.id));
        }
        await batch.commit();
      }
    }, 'Could not empty Trash. Check your connection and permissions.');
  }
}
