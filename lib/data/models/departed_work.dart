/// One file a departed tutor uploaded, for the Registrar's audit.
class DepartedFile {
  final String id;
  final String name;

  /// Needed to pick a replacement tutor when the file is handed over.
  final String subjectId;
  final String? topic;

  /// True while the school holds it, false once handed to another tutor.
  final bool held;

  const DepartedFile({
    required this.id,
    required this.name,
    required this.subjectId,
    this.topic,
    required this.held,
  });
}

/// What a tutor who left had on record. Nothing here is deleted by leaving;
/// the Registrar reviews it and signs off.
class DepartedWork {
  final List<DepartedFile> files;
  final int assignments;
  final int reports;
  final int posts;

  const DepartedWork({
    required this.files,
    required this.assignments,
    required this.reports,
    required this.posts,
  });

  int get heldFiles => files.where((f) => f.held).length;
  int get handedOverFiles => files.length - heldFiles;

  /// Held files still need a decision from the Registrar.
  bool get hasWorkToResolve => heldFiles > 0;
}
