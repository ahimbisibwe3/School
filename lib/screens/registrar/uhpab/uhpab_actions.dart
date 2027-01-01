// ignore_for_file: invalid_use_of_protected_member

part of 'uhpab_screen.dart';

extension _UhpabActions on _UhpabScreenState {
  Future<void> _upload() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: UploadRules.allowedExtensions,
    );
    final file = picked?.files.single;
    final path = file?.path;
    if (file == null || path == null || !mounted) return;
    if (!UploadRules.isExtensionAllowed(file.extension ?? '') ||
        file.size == 0 ||
        !UploadRules.isWithinSizeLimit(file.size)) {
      _say(
        'Choose a picture or document of at most '
        '${UploadRules.maxFileSizeLabel}.',
      );
      return;
    }
    await _run(
      () => _repository.addDocument(_admissionNumber, File(path), file.name),
      'Uploaded as a draft. Publish it for the student to see it.',
    );
  }

  Future<void> _documentAction(String action, UhpabDocument document) async {
    switch (action) {
      case 'publish':
        await _run(
          () => _repository.saveDocument(_admissionNumber, document.withPublished(true)),
          'Published.',
        );
      case 'recall':
        await _run(
          () => _repository.saveDocument(_admissionNumber, document.withPublished(false)),
          'Recalled. The student no longer sees it.',
        );
      case 'delete':
        if (await _confirm('Delete this file?', document.title, 'Delete') &&
            mounted) {
          await _run(
            () => _repository.deleteDocument(_admissionNumber, document),
            'Deleted.',
          );
        }
    }
  }

  /// Publishes this student's typed marks for the current semester. The
  /// status is not touched; set, class and semester publishing stay under
  /// Results.
  Future<void> _publishStudentMarks() async {
    final String? semesterKey;
    try {
      semesterKey =
          (await SemesterCalendarRepository().watch().first).startsOn;
    } catch (_) {
      _say('Could not read the current semester. Check your connection.');
      return;
    }
    if (semesterKey == null) {
      _say('Set when this semester starts before publishing marks.');
      return;
    }
    if (!mounted) return;
    final key = semesterKey;
    final go = await _confirm(
      "Publish this student's marks?",
      'The typed marks of this semester become visible to '
      '${widget.student.name}. A registered paper with no result is '
      'recorded as missed. The status does not change. Unpaid fees still '
      'hide them until the Bursar allows viewing.',
      'Publish',
    );
    if (!go || !mounted) return;
    await _run(
      () => UhpabPublishRepository().publishStudentMarks(
        student: widget.student,
        semesterKey: key,
      ),
      'Marks published.',
    );
  }
}
