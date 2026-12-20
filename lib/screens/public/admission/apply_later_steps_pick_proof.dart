// ignore_for_file: invalid_use_of_protected_member
part of 'apply_screen.dart';

extension _ApplyLaterStepsPickProof on _ApplyScreenState {
  Future<void> _pickProof() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _proofTypes,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null || !mounted) return;
    String? problem;
    if (!_proofTypes.contains((file.extension ?? '').toLowerCase())) {
      problem = 'The screenshot must be a JPG or PNG picture.';
    } else if (bytes.isEmpty || bytes.length > _proofMax) {
      problem = '${file.name} is empty or larger than 3 MB.';
    }
    setState(() {
      _error = problem == null ? null : UnknownFailure(problem);
      if (problem == null) _form.paymentProof = (name: file.name, bytes: bytes);
    });
  }
}
