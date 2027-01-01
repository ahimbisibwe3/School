// ignore_for_file: invalid_use_of_protected_member
part of 'registration_card.dart';

extension _RegistrationCardStatePapers on _RegistrationCardState {
  /// The candidates, plus any saved paper that has since dropped off the list.
  List<RegisteredPaper> get _papers {
    final listed = {for (final p in widget.candidates) p.subjectId};
    return [
      ...widget.candidates,
      for (final p in widget.saved?.papers ?? <RegisteredPaper>[])
        if (!listed.contains(p.subjectId)) p,
    ];
  }

  Future<void> _save() async {
    await widget.onSave([
      for (final p in _papers)
        if (_ticked.contains(p.subjectId)) p,
    ]);
    if (mounted) setState(() => _dirty = false);
  }
}
