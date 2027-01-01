// ignore_for_file: invalid_use_of_protected_member
part of 'admission_number_dialog.dart';

extension _AdmissionNumberDialogStateSuggest on _AdmissionNumberDialogState {
  /// The Registrar's number for this name and programme, when only one
  /// student matches. Checked before saving, and still editable.
  Future<void> _suggest() async {
    final name = widget.studentName;
    final programme = widget.programme;
    if (name == null || programme == null) return;
    final enrolled = context.read<EnrolledStudentsProvider>();
    try {
      final students =
          await enrolled.watch().first.timeout(const Duration(seconds: 4));
      final found = suggestAdmissionNumber(name, programme, students);
      if (found != null && mounted && _admissionNumber.text.isEmpty) {
        setState(() {
          _admissionNumber.text = found;
          _suggested = true;
        });
      }
    } catch (_) {
      // Not readable now: the number is typed.
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final mismatch = AdmissionNumber.basicError(_admissionNumber.text);
      if (mismatch != null) throw UnknownFailure(mismatch);
      await widget.repository.attachAdmissionNumber(widget.paymentNumber, _admissionNumber.text);
      if (mounted) Navigator.of(context).pop();
    } on SentForApproval catch (e) {
      // Queued, not an error: close, so it cannot be sent twice.
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }
}
