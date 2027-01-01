// ignore_for_file: invalid_use_of_protected_member

part of 'apply_screen.dart';

const _documentTypes = ['jpg', 'jpeg', 'png', 'heic', 'pdf'];
const _documentMax = 3 * 1024 * 1024;
const _documentsTotalMax = 6 * 1024 * 1024;
const _documentsMax = 6;
const _proofTypes = ['jpg', 'jpeg', 'png'];
const _proofMax = 3 * 1024 * 1024;

/// Steps 3 and 4: grades and documents, then the fee.
extension _ApplyLaterSteps on _ApplyScreenState {
  void _addSubject() {
    final name = _form.newSubject.text.trim();
    final taken = _form.subjects
        .any((s) => s.toLowerCase() == name.toLowerCase());
    if (name.length < 2 || taken || _form.subjects.length >= 15) return;
    setState(() {
      _form.subjects.add(name);
      _form.newSubject.clear();
    });
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _documentTypes,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null || !mounted) return;

    final total = _form.documents
        .fold<int>(bytes.length, (sum, d) => sum + d.bytes.length);
    String? problem;
    if (!_documentTypes.contains((file.extension ?? '').toLowerCase())) {
      problem = 'Attach a photo (JPG, PNG, HEIC) or a PDF.';
    } else if (bytes.isEmpty || bytes.length > _documentMax) {
      problem = '${file.name} is empty or larger than 3 MB.';
    } else if (total > _documentsTotalMax ||
        _form.documents.length >= _documentsMax) {
      problem = 'You can attach up to 6 documents, 6 MB together.';
    }
    setState(() {
      _error = problem == null ? null : UnknownFailure(problem);
      if (problem == null) {
        _form.documents.add((name: file.name, bytes: bytes));
      }
    });
  }
}
