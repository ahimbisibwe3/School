// ignore_for_file: invalid_use_of_protected_member

part of 'public_compose_screen.dart';

extension _PublicComposeActions on _PublicComposeScreenState {
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      setState(() {
        _eventDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: UploadRules.allowedExtensions,
    );
    if (result == null || !mounted) return;

    String? problem;
    final added = <PostFile>[];
    for (final picked in result.files) {
      final path = picked.path;
      if (path == null ||
          !UploadRules.isExtensionAllowed(picked.extension ?? '')) {
        problem = '${picked.name} cannot be uploaded.';
      } else if (picked.size == 0 ||
          !UploadRules.isWithinSizeLimit(picked.size)) {
        problem = '${picked.name} is empty or larger than '
            '${UploadRules.maxFileSizeLabel}.';
      } else if (_files.length + added.length >= _PublicComposeScreenState._maxFiles) {
        problem = 'A post can have at most ${_PublicComposeScreenState._maxFiles} files.';
      } else {
        added.add((name: picked.name, file: File(path)));
      }
    }
    setState(() {
      _files.addAll(added);
      _fileError = problem;
    });
  }
}
