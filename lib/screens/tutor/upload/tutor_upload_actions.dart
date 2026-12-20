// ignore_for_file: invalid_use_of_protected_member

part of 'tutor_upload_screen.dart';

extension _TutorUploadActions on _TutorUploadScreenState {
  Future<void> _pickFile() async {
    _localError = null;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: UploadRules.allowedExtensions,
    );
    if (result == null || result.files.isEmpty) return; // user cancelled

    final picked = result.files.single;
    if (picked.path == null) {
      setState(() {
        _localError =
            const UnknownFailure('Could not access the selected file.');
      });
      return;
    }

    final file = File(picked.path!);
    final extension = picked.extension ?? '';
    final size = picked.size;

    // Check locally before using data.
    try {
      _storageService.validateBeforeUpload(
        fileSizeBytes: size,
        fileExtension: extension,
      );
    } on AppFailure catch (e) {
      setState(() {
        _localError = e;
        _selectedFile = null;
        _fileName = null;
        _fileExtension = null;
        _fileSizeBytes = null;
      });
      return;
    }

    setState(() {
      _selectedFile = file;
      _fileName = picked.name;
      _fileExtension = extension;
      _fileSizeBytes = size;
      _localError = null;
    });
  }

  void _clearFile() {
    setState(() {
      _selectedFile = null;
      _fileName = null;
      _fileExtension = null;
      _fileSizeBytes = null;
      _localError = null;
    });
  }

  bool get _canUpload {
    final subject = _resolveSubject();
    final needsTopic = subject != null && _topicRequired(subject);
    return cleanCategory(_categoryController.text) != null &&
        _selectedFile != null &&
        !_isSubmitting &&
        (!needsTopic || _topic != null);
  }
}
