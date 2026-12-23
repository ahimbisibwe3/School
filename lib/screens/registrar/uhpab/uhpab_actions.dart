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

  Future<void> _postPublicly() async {
    final go = await _confirm(
      'Post results publicly?',
      'The post is public, without sign-in. It shows all results, '
      'including students with unpaid fees.',
      'Continue',
    );
    if (go && mounted) await context.push(AppRoutes.publicNew);
  }
}
