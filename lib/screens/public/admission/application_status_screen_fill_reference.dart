// ignore_for_file: invalid_use_of_protected_member
part of 'application_status_screen.dart';

extension _ApplicationStatusScreenStateFillReference on _ApplicationStatusScreenState {
  Future<void> _fillReference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(admissionReferenceKey);
      if (saved != null && mounted && _reference.text.isEmpty) {
        _reference.text = saved;
      }
    } catch (_) {
      // The applicant types it instead.
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AdmissionFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() => _run(() async {
        setState(() => _state = null);
        final state = await _api.status(
            _reference.text.trim(), _phone.text.trim());
        if (mounted) setState(() => _state = state);
      });

  Future<void> _pickProof() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null || !mounted) return;
    final big = bytes.isEmpty || bytes.length > 3 * 1024 * 1024;
    setState(() {
      _error = big
          ? UnknownFailure('${file.name} is empty or larger than 3 MB.')
          : null;
      if (!big) _proof = (name: file.name, bytes: bytes);
    });
  }
}
