import 'package:cloud_firestore/cloud_firestore.dart';

part 'trash_item_trash_restore.dart';

/// What can be in Trash; the wire name matches `trashCollection()` in the
/// rules. Students are never trashed.
enum TrashKind {
  disciplineReport('discipline_report', 'Discipline report', 'discipline_reports'),
  subject('subject', 'Subject', 'subjects'),
  tutorAssignment('tutor_assignment', 'Tutor assignment', 'tutor_assignments'),
  timetable('timetable', 'Timetable', 'timetables');

  final String wire;
  final String label;

  /// The Firestore collection the original lived in.
  final String collection;
  const TrashKind(this.wire, this.label, this.collection);

  /// Null for a kind this app does not know.
  static TrashKind? parse(String? wire) {
    for (final k in TrashKind.values) {
      if (k.wire == wire) return k;
    }
    return null;
  }
}

/// A deleted document and a copy of its data, waiting for restore or the
/// semester clean.
class TrashItem {
  final String id;
  final TrashKind kind;
  final String label;

  /// `collection/id` of the original.
  final String originalPath;
  final Map<String, dynamic> snapshot;
  final String deletedBy;
  final DateTime deletedAt;

  const TrashItem({
    required this.id,
    required this.kind,
    required this.label,
    required this.originalPath,
    required this.snapshot,
    required this.deletedBy,
    required this.deletedAt,
  });

  /// The original's id, the last part of [originalPath].
  String get originalId => originalPath.split('/').last;

  /// Null when the kind is unknown, so the screen skips it.
  static TrashItem? fromMap(String id, Map<String, dynamic> data) {
    final kind = TrashKind.parse(data['kind'] as String?);
    final path = data['originalPath'] as String?;
    if (kind == null || path == null) return null;
    return TrashItem(
      id: id,
      kind: kind,
      label: data['label'] as String? ?? path,
      originalPath: path,
      snapshot: Map<String, dynamic>.from(data['snapshot'] as Map? ?? const {}),
      deletedBy: data['deletedBy'] as String? ?? '',
      // A write made here has no server time yet.
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Name or kind contains [query], or the date (YYYY-MM-DD) starts with it.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        kind.label.toLowerCase().contains(q) ||
        _day(deletedAt).startsWith(q);
  }

  /// Newest first.
  static List<TrashItem> sorted(Iterable<TrashItem> items) =>
      [...items]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
