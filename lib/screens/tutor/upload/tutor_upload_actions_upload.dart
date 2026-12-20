// ignore_for_file: invalid_use_of_protected_member
part of 'tutor_upload_screen.dart';

extension _TutorUploadActionsUpload on _TutorUploadScreenState {
  Future<void> _upload() async {
    if (!_canUpload) return;

    final contentProvider = context.read<ContentProvider>();
    final auth = context.read<AuthProvider>();
    final subject = _resolveSubject();

    if (subject == null || auth.firebaseUser == null) return;

    setState(() {
      _isSubmitting = true;
      _uploadError = null;
    });

    try {
      await contentProvider.uploadContent(
        subjectId: subject.id,
        tutorId: auth.firebaseUser!.uid,
        category: cleanCategory(_categoryController.text)!,
        file: _selectedFile!,
        fileName: _fileName!,
        fileExtension: _fileExtension!,
        fileSizeBytes: _fileSizeBytes!,
        topic: _topic,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File uploaded successfully.')),
      );
      Navigator.of(context).pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadError = e;
        _isSubmitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadError = UnknownFailure(e.toString());
        _isSubmitting = false;
      });
    }
  }

  /// Subject from `extra`, or null.
  Subject? _resolveSubject() {
    final extra = GoRouterState.of(context).extra;
    if (extra is Subject) return extra;
    return null;
  }
}
