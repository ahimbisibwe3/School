part of 'uhpab.dart';

/// Everything UHPAB on record for one student, in class order.
class UhpabResults {
  /// The student has results, but unpaid fees hold them.
  final bool blocked;
  final List<UhpabUnit> units;
  final List<UhpabDocument> documents;

  UhpabResults({
    this.blocked = false,
    List<UhpabUnit> units = const [],
    List<UhpabDocument> documents = const [],
  })  : units = [...units]..sort((a, b) {
            if (a.year != b.year) return b.year - a.year;
            if (a.semester != b.semester) return b.semester - a.semester;
            return a.subjectName.compareTo(b.subjectName);
          }),
        // Ids are upload times, so newest first.
        documents = [...documents]..sort((a, b) => b.id.compareTo(a.id));

  /// A mark is published only if its subject is in `publishedUnits`, which
  /// only the Registrar can add to. The `published` flag inside the unit
  /// itself can be written by an assistant, so it is not trusted here.
  factory UhpabResults.fromRecord(Map<String, dynamic>? data) {
    final units = data?['units'] as Map? ?? const {};
    final documents = data?['documents'] as Map? ?? const {};
    final published = {
      for (final id in data?['publishedUnits'] as List? ?? const []) '$id',
    };
    return UhpabResults(
      units: [
        for (final e in units.entries)
          UhpabUnit.fromMap(e.key as String, e.value as Map)
              .withPublished(published.contains(e.key)),
      ],
      documents: [
        for (final e in documents.entries)
          UhpabDocument.fromMap(e.key as String, e.value as Map),
      ],
    );
  }

  /// The Worker's answer to a student: published items only.
  factory UhpabResults.fromWorker(Map<String, dynamic> data) => UhpabResults(
        blocked: data['blocked'] == true,
        units: [
          for (final u in data['units'] as List)
            UhpabUnit.fromMap((u as Map)['subjectId'] as String, u),
        ],
        documents: [
          for (final d in data['documents'] as List)
            UhpabDocument.fromMap((d as Map)['id'] as String, d),
        ],
      );

  bool get isEmpty => units.isEmpty && documents.isEmpty;
}
