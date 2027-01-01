// ignore_for_file: invalid_use_of_protected_member
part of 'admission_detail_screen.dart';

extension _AdmissionDetailScreenStateLoad on _AdmissionDetailScreenState {
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = widget.record.id;
      final files = await _api.files(id);
      if (!mounted) return;
      setState(() {
        _documents = [
          for (final f in files)
            if (f.file != 'photo') f,
        ];
      });
      if (files.any((f) => f.file == 'photo')) {
        final photo = await _api.fileBytes(id, 'photo');
        if (mounted) setState(() => _photo = photo);
      }
    } on AdmissionFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(AdmissionFile document) async {
    setState(() {
      _saving = document.file;
      _error = null;
    });
    try {
      final bytes = await _api.fileBytes(widget.record.id, document.file);
      if (!mounted) return;
      await saveToPhone(context, document.name, bytes);
    } on AdmissionFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  Future<void> _admit() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            AdmitApplicantScreen(record: widget.record, photo: _photo),
      ),
    );
    // Back to the list, which reloads.
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  Future<void> _decide(String stage, {String reason = ''}) async {
    setState(() => _busy = true);
    try {
      await _api.decide(widget.record.id, stage, reason: reason);
      if (!mounted) return;
      setState(() {
        _stage = stage;
        _reason = reason;
        _changed = true;
      });
    } on AdmissionFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
